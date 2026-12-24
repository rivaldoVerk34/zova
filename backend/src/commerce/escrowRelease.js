// Séquestre : UNE seule logique de libération (commission, crédit, écritures,
// statuts, notification) utilisée par l'acheteur, le QR, le worker et l'arbitrage.
// Remplace releaseEscrow, releaseEscrowSystem, resolveDispute, verifyAndReleaseQrToken
// (commerce.repository.js) et escrowQr.service.js.
import crypto from 'crypto';
import { db } from '../config/database.js';
import { creditAvailable } from '../wallet/wallet.service.js';
import { toMinor, fromMinor, rateToBps } from '../wallet/currency.js';

const feeRate = Number(process.env.ESCROW_FEE_RATE ?? '0.05');
if (!Number.isFinite(feeRate) || feeRate < 0 || feeRate >= 1) throw new Error('[escrow] ESCROW_FEE_RATE invalide');
const intEnv = (name, def) => {
  const n = parseInt(process.env[name] ?? '', 10);
  return Number.isInteger(n) && n > 0 ? n : def;
};

export const PLATFORM_FEE_RATE = feeRate;
export const AUTO_RELEASE_DAYS = intEnv('ESCROW_AUTO_RELEASE_DAYS', 7);
export const UNSHIPPED_REFUND_DAYS = intEnv('ESCROW_UNSHIPPED_REFUND_DAYS', 14);
const QR_TTL_MINUTES = 15;

const FEE_BPS = rateToBps(PLATFORM_FEE_RATE);

// Calcul en unités mineures entières (0 décimale en XOF, 2 en USD/EUR) : la commission
// est arrondie à l'unité mineure, sans dérive de virgule flottante.
export function splitAmount(amount, currency) {
  const totalMinor = toMinor(amount, currency);
  const feeMinor = Math.round((totalMinor * FEE_BPS) / 10000);
  return {
    total: fromMinor(totalMinor, currency),
    fee: fromMinor(feeMinor, currency),
    payout: fromMinor(totalMinor - feeMinor, currency),
  };
}

const ref = (prefix) => `${prefix}-${crypto.randomUUID()}`;
const history = (trx, orderId, status, note) =>
  trx.query(`INSERT INTO order_status_history (order_id, status, note) VALUES ($1, $2, $3)`, [orderId, status, note]);
const notify = (trx, { recipientId, actorId = recipientId, type, orderId, title, body }) =>
  trx.query(
    `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
     VALUES ($1, $2, $3, $4, 'order', $5, $6)`,
    [recipientId, actorId, type, orderId, title, body]
  );
const audit = (trx, userId, action, holdId, data) =>
  trx.query(
    `INSERT INTO audit_logs (user_id, action, entity_type, entity_id, new_values) VALUES ($1, $2, 'escrow_hold', $3, $4)`,
    [userId, action, holdId, JSON.stringify(data)]
  );

/** Libération : seul point d'entrée qui crédite le vendeur. */
async function releaseHoldCore(trx, hold, { reason, fromStatuses = ['held'], orderStatus = 'delivered', note, actorId = null }) {
  const currency = String(hold.currency).trim();
  const { fee, payout } = splitAmount(hold.amount, currency);

  const upd = await trx.query(
    `UPDATE escrow_holds
     SET status = 'released', released_at = NOW(),
         platform_fee = $2, seller_payout = $3, release_reason = $4,
         qr_token = NULL, qr_token_expires_at = NULL,
         resolved_by = $5, resolved_at = CASE WHEN $5::uuid IS NULL THEN NULL ELSE NOW() END
     WHERE id = $1 AND status = ANY($6::text[])
     RETURNING id`,
    [hold.id, fee, payout, reason, actorId, fromStatuses]
  );
  if (!upd.rows[0]) return { released: false };

  if (payout > 0) {
    await creditAvailable(trx, hold.seller_id, payout, {
      currency, entryType: 'escrow_release', refType: 'escrow_hold', refId: hold.id,
      idempotencyKey: `escrow_release:${hold.id}`, earned: true,
      metadata: { reason, fee },
    });
  }

  if (fee > 0) {
    await trx.query(
      `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'platform_fee', $4, $6, 'completed', $5)`,
      [hold.seller_id, hold.order_id, ref('FEE'), fee, `escrow_${reason}`, currency]
    );
    await trx.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
       VALUES ('escrow_commission', $1, $2, $4, $3)`,
      [hold.order_id, fee, JSON.stringify({ reason, rate: PLATFORM_FEE_RATE }), currency]
    );
  }
  await trx.query(
    `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
     VALUES ($1, $2, $3, 'escrow_release', $4, $6, 'completed', $5)`,
    [hold.seller_id, hold.order_id, ref('PAYOUT'), payout, `escrow_${reason}`, currency]
  );

  await trx.query(
    `UPDATE orders SET status = $2, delivered_at = COALESCE(delivered_at, NOW()), updated_at = NOW() WHERE id = $1`,
    [hold.order_id, orderStatus]
  );
  await history(trx, hold.order_id, orderStatus, note);
  await notify(trx, {
    recipientId: hold.seller_id, type: 'order_update', orderId: hold.order_id, title: 'Fonds libérés 🎉',
    body: `${payout} ${currency} ont été crédités à votre solde disponible (commission ${PLATFORM_FEE_RATE * 100} % : ${fee} ${currency}).`,
  });

  return { released: true, fee, payout };
}

/** Remboursement : l'argent n'est PAS rendu ici, il entre dans la file needs_refund. */
async function refundHoldCore(trx, hold, { reason, fromStatuses, note, actorId = null }) {
  const upd = await trx.query(
    `UPDATE escrow_holds
     SET status = 'refund_pending', release_reason = $2, qr_token = NULL, qr_token_expires_at = NULL,
         resolved_by = $3, resolved_at = CASE WHEN $3::uuid IS NULL THEN NULL ELSE NOW() END
     WHERE id = $1 AND status = ANY($4::text[])
     RETURNING id`,
    [hold.id, reason, actorId, fromStatuses]
  );
  if (!upd.rows[0]) return { refunded: false };

  await trx.query(`UPDATE payments SET status = 'needs_refund' WHERE order_id = $1 AND status = 'approved'`, [hold.order_id]);
  await trx.query(`UPDATE orders SET status = 'refunded', updated_at = NOW() WHERE id = $1`, [hold.order_id]);
  await history(trx, hold.order_id, 'refunded', note);
  await notify(trx, {
    recipientId: hold.buyer_id, type: 'order_update', orderId: hold.order_id,
    title: 'Remboursement en cours', body: 'Ta commande sera remboursée : le remboursement est en cours de traitement.',
  });
  return { refunded: true };
}

// ── Acheteur ────────────────────────────────────────────────────────────
export async function releaseByBuyer(orderId, buyerId) {
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE order_id = $1 AND buyer_id = $2 FOR UPDATE`,
      [orderId, buyerId]
    );
    const hold = rows[0];
    if (!hold) return { found: false };
    if (hold.status !== 'held') return { found: true, released: false, status: hold.status };

    const r = await releaseHoldCore(trx, hold, {
      reason: 'buyer_confirmed', note: "Réception confirmée par l'acheteur — fonds libérés",
    });
    return { found: true, released: r.released, amount: hold.amount };
  });
}

// ── Worker : livraison + AUTO_RELEASE_DAYS jours, sans litige ───────────
export async function findReleasableHolds() {
  const { rows } = await db.query(
    `SELECT eh.id FROM escrow_holds eh JOIN orders o ON o.id = eh.order_id
     WHERE eh.status = 'held' AND o.delivered_at IS NOT NULL
       AND o.delivered_at < NOW() - make_interval(days => $1)
     ORDER BY o.delivered_at ASC LIMIT 200`,
    [AUTO_RELEASE_DAYS]
  );
  return rows;
}

export async function releaseSystem(holdId) {
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT eh.* FROM escrow_holds eh JOIN orders o ON o.id = eh.order_id
       WHERE eh.id = $1 AND eh.status = 'held' AND o.delivered_at IS NOT NULL
         AND o.delivered_at < NOW() - make_interval(days => $2)
       FOR UPDATE OF eh`,
      [holdId, AUTO_RELEASE_DAYS]
    );
    if (!rows[0]) return { released: false };
    return releaseHoldCore(trx, rows[0], {
      reason: 'auto_release',
      note: `Libération automatique ${AUTO_RELEASE_DAYS} jours après la livraison, sans litige`,
    });
  });
}

// ── Worker : jamais expédié → remboursement de l'acheteur ───────────────
export async function findUnshippedHolds() {
  const { rows } = await db.query(
    `SELECT eh.id FROM escrow_holds eh JOIN orders o ON o.id = eh.order_id
     WHERE eh.status = 'held' AND o.shipped_at IS NULL AND o.delivered_at IS NULL
       AND eh.created_at < NOW() - make_interval(days => $1)
     ORDER BY eh.created_at ASC LIMIT 200`,
    [UNSHIPPED_REFUND_DAYS]
  );
  return rows;
}

export async function refundUnshipped(holdId) {
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT eh.* FROM escrow_holds eh JOIN orders o ON o.id = eh.order_id
       WHERE eh.id = $1 AND eh.status = 'held' AND o.shipped_at IS NULL AND o.delivered_at IS NULL
         AND eh.created_at < NOW() - make_interval(days => $2)
       FOR UPDATE OF eh`,
      [holdId, UNSHIPPED_REFUND_DAYS]
    );
    if (!rows[0]) return { refunded: false };
    return refundHoldCore(trx, rows[0], {
      reason: 'never_shipped', fromStatuses: ['held'],
      note: `Commande non expédiée après ${UNSHIPPED_REFUND_DAYS} jours : remboursement`,
    });
  });
}

// ── Expédition / livraison : à appeler depuis le code qui gère les commandes ──
// Le vendeur déclare l'expédition (paid|preparing → shipped).
export async function markShipped(orderId, sellerId) {
  const { rows } = await db.query(
    `UPDATE orders SET status = 'shipped', shipped_at = COALESCE(shipped_at, NOW()), updated_at = NOW()
     WHERE id = $1 AND seller_id = $2 AND status IN ('paid', 'preparing') RETURNING id`,
    [orderId, sellerId]
  );
  return { found: rows.length > 0 };
}
// Livraison confirmée par un tiers de confiance (transporteur, système). Elle démarre le
// délai de libération automatique. La confirmation de l'acheteur passe par releaseByBuyer.
export async function markDelivered(orderId) {
  const { rows } = await db.query(
    `UPDATE orders SET status = 'delivered', delivered_at = COALESCE(delivered_at, NOW()), updated_at = NOW()
     WHERE id = $1 AND status = 'shipped' RETURNING id`,
    [orderId]
  );
  return { found: rows.length > 0 };
}

// ── QR (remise en main propre) : un seul système, jeton expirant 15 min ─
export async function generateQrToken(holdId, sellerId) {
  const { rows } = await db.query(
    `SELECT id FROM escrow_holds WHERE id = $1 AND seller_id = $2 AND status = 'held'`,
    [holdId, sellerId]
  );
  if (!rows[0]) return { found: false };
  const token = `ZOVA-ESCROW-${crypto.randomUUID().replace(/-/g, '')}`;
  await db.query(
    `UPDATE escrow_holds SET qr_token = $1, qr_token_expires_at = NOW() + make_interval(mins => $2) WHERE id = $3`,
    [token, QR_TTL_MINUTES, holdId]
  );
  return { found: true, token };
}

export async function releaseByQr(qrToken, buyerId) {
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(`SELECT * FROM escrow_holds WHERE qr_token = $1 FOR UPDATE`, [qrToken]);
    const hold = rows[0];
    if (!hold) return { found: false };
    if (hold.status !== 'held') return { found: true, released: false, reason: 'ALREADY_RESOLVED' };
    if (!hold.qr_token_expires_at || new Date(hold.qr_token_expires_at) < new Date()) {
      return { found: true, released: false, reason: 'EXPIRED' };
    }
    if (hold.buyer_id !== buyerId) return { found: true, released: false, reason: 'NOT_BUYER' };

    const r = await releaseHoldCore(trx, hold, {
      reason: 'qr_handover', note: 'Remise en main propre confirmée via QR Code',
    });
    return { found: true, released: r.released, amount: hold.amount, fee: r.fee, payout: r.payout };
  });
}

// ── Arbitrage admin ─────────────────────────────────────────────────────
export async function resolveDispute(holdId, decision, adminId) {
  if (!['refund', 'release'].includes(decision)) {
    const err = new Error('Décision invalide : "refund" ou "release" attendu');
    err.status = 400;
    err.code = 'INVALID_DECISION';
    throw err;
  }
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE id = $1 AND status = 'disputed' FOR UPDATE`,
      [holdId]
    );
    const hold = rows[0];
    if (!hold) return { found: false };

    if (decision === 'refund') {
      await refundHoldCore(trx, hold, {
        reason: 'dispute_refund', fromStatuses: ['disputed'], actorId: adminId,
        note: 'Litige résolu : remboursement validé par un admin',
      });
    } else {
      await releaseHoldCore(trx, hold, {
        reason: 'dispute_release', fromStatuses: ['disputed'], orderStatus: 'delivered', actorId: adminId,
        note: "Litige résolu : libération des fonds au vendeur validée par l'administrateur",
      });
    }
    await audit(trx, adminId, 'escrow.dispute_resolved', hold.id, { decision });
    return { found: true, decision };
  });
}

/** Une fois l'argent réellement rendu à l'acheteur (hors système) : clôture. */
export async function completeRefund(holdId, adminId, gatewayRef = null) {
  return db.systemTransaction(async (trx) => {
    const { rows } = await trx.query(
      `UPDATE escrow_holds SET status = 'refunded', updated_at = NOW()
       WHERE id = $1 AND status = 'refund_pending' RETURNING id, order_id`,
      [holdId]
    );
    if (!rows[0]) return { found: false };
    await trx.query(`UPDATE payments SET status = 'refunded' WHERE order_id = $1 AND status = 'needs_refund'`, [rows[0].order_id]);
    await audit(trx, adminId, 'escrow.refund_completed', holdId, { gatewayRef });
    return { found: true };
  });
}
