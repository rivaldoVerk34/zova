// Exécute les retraits 'pending'. `sendPayout` est fourni par l'appelant (passerelle
// Mobile Money) : sans lui, rien n'est traité et aucun retrait n'est remboursé à tort.
//
// sendPayout({ reference, amount, currency, method, destination }) doit :
//   - utiliser `reference` (= payouts.id) comme clé d'idempotence côté passerelle,
//   - renvoyer { gatewayRef } en cas de succès,
//   - lever une erreur avec err.permanent = true si le refus est définitif
//     (numéro invalide, compte inexistant...), sinon l'erreur est considérée transitoire.
import { db } from '../config/database.js';
import { creditAvailable } from './wallet.service.js';

const LOCK_TIMEOUT_MINUTES = 10;
const MAX_ATTEMPTS = 5;

async function claimBatch(limit) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT id FROM payouts
       WHERE status = 'pending'
         AND (locked_at IS NULL OR locked_at < NOW() - make_interval(mins => $2))
       ORDER BY created_at ASC
       LIMIT $1
       FOR UPDATE SKIP LOCKED`,
      [limit, LOCK_TIMEOUT_MINUTES]
    );
    if (!rows.length) return [];
    const upd = await trx.query(
      `UPDATE payouts SET locked_at = NOW(), attempts = attempts + 1
       WHERE id = ANY($1::uuid[]) RETURNING *`,
      [rows.map((r) => r.id)]
    );
    return upd.rows;
  });
}

async function markCompleted(payout, gatewayRef) {
  await db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `UPDATE payouts SET status = 'completed', gateway_ref = $2, processed_at = NOW(), locked_at = NULL
       WHERE id = $1 AND status = 'pending' RETURNING id, creator_id, fee_amount, is_express, currency_code`,
      [payout.id, gatewayRef || null]
    );
    const p = rows[0];
    if (!p || Number(p.fee_amount) <= 0) return;
    // La commission n'est un revenu qu'une fois le retrait réellement payé.
    await trx.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
       VALUES ($1, $2, $3, $4, $5)`,
      [p.is_express ? 'withdrawal_fee_express' : 'withdrawal_fee', p.id, p.fee_amount, p.currency_code,
       JSON.stringify({ creatorId: p.creator_id })]
    );
  });
}

async function markFailed(payout, reason) {
  await db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `UPDATE payouts SET status = 'failed', failure_reason = $2, processed_at = NOW(), locked_at = NULL
       WHERE id = $1 AND status = 'pending' RETURNING id, creator_id, amount, fee_amount, currency_code`,
      [payout.id, String(reason).slice(0, 500)]
    );
    const p = rows[0];
    if (!p) return;
    // Rend au créateur le montant brut débité (net + frais), une seule fois.
    await creditAvailable(trx, p.creator_id, Number(p.amount) + Number(p.fee_amount), {
      currency: p.currency_code, entryType: 'payout_refund', refType: 'payout', refId: p.id,
      idempotencyKey: `payout_refund:${p.id}`, withdrawn: true,
    });
  });
}

export async function processPendingPayouts({ sendPayout, batchSize = 10 } = {}) {
  if (typeof sendPayout !== 'function') return { skipped: true, completed: 0, failed: 0, retried: 0 };

  const claimed = await claimBatch(batchSize);
  const stats = { skipped: false, completed: 0, failed: 0, retried: 0 };

  for (const p of claimed) {
    try {
      if (p.attempts > MAX_ATTEMPTS) {
        throw Object.assign(new Error('Nombre maximal de tentatives atteint'), { permanent: true });
      }
      const res = await sendPayout({
        reference: p.id,
        amount: Number(p.amount),
        currency: p.currency_code,
        method: p.payout_method,
        destination: p.destination_account,
      });
      await markCompleted(p, res?.gatewayRef);
      stats.completed++;
    } catch (err) {
      if (err.permanent) {
        await markFailed(p, err.message);
        stats.failed++;
      } else {
        await db.query(
          `UPDATE payouts SET locked_at = NULL, failure_reason = $2 WHERE id = $1 AND status = 'pending'`,
          [p.id, String(err.message).slice(0, 500)]
        );
        stats.retried++;
      }
    }
  }
  return stats;
}
