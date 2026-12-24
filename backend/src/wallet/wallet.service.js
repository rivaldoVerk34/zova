// Portefeuille unique par utilisateur ET par devise : wallet_balances + journal wallet_entries.
// Tout mouvement d'argent passe par postEntry() : verrou de ligne, solde jamais négatif,
// arrondi propre à la devise, et clé d'idempotence unique (un même événement ne crédite
// jamais deux fois). Aucune conversion entre devises n'est faite ici.
import { db } from '../config/database.js';
import { AppError, ValidationError } from '../core/errors/AppError.js';
import {
  normalizeCurrency, roundMoney, toMinor, fromMinor, feeOf, assertAmount, minWithdrawal,
} from './currency.js';

// Devise utilisée quand l'appelant n'en précise pas (retraits, lecture du solde).
export const DEFAULT_CURRENCY = normalizeCurrency(process.env.DEFAULT_CURRENCY || 'XOF');
const BUCKET_COLUMN = { available: 'balance', pending: 'pending_balance' };

async function lockAccount(trx, userId, currency) {
  await trx.query(
    `INSERT INTO wallet_balances (user_id, currency) VALUES ($1, $2)
     ON CONFLICT (user_id, currency) DO NOTHING`,
    [userId, currency]
  );
  const { rows } = await trx.query(
    `SELECT id, balance, pending_balance FROM wallet_balances
     WHERE user_id = $1 AND currency = $2 FOR UPDATE`,
    [userId, currency]
  );
  return rows[0];
}

/**
 * Écrit un mouvement. amount > 0 crédite, amount < 0 débite. `currency` est obligatoire.
 * earned: compte dans total_earned. withdrawn: compte dans total_withdrawn
 * (un crédit avec withdrawn=true annule un retrait, ex. payout échoué).
 */
export async function postEntry(trx, {
  userId, currency, bucket, amount, entryType,
  refType = null, refId = null, idempotencyKey, metadata = null,
  earned = false, withdrawn = false,
}) {
  const cur = normalizeCurrency(currency);
  const column = BUCKET_COLUMN[bucket];
  const delta = roundMoney(amount, cur);
  if (!column) throw new AppError('Bucket de portefeuille invalide', 500, 'LEDGER_BUCKET');
  if (!Number.isFinite(delta) || delta === 0) throw new AppError('Montant de mouvement invalide', 400, 'INVALID_AMOUNT');
  if (!idempotencyKey) throw new AppError("Clé d'idempotence requise", 500, 'LEDGER_KEY_REQUIRED');

  const account = await lockAccount(trx, userId, cur);

  const dup = await trx.query(`SELECT 1 FROM wallet_entries WHERE idempotency_key = $1`, [idempotencyKey]);
  if (dup.rows[0]) return { applied: false, accountId: account.id };

  const next = fromMinor(toMinor(account[column], cur) + toMinor(delta, cur), cur);
  if (next < 0) throw new AppError('Solde insuffisant', 402, 'INSUFFICIENT_BALANCE');

  await trx.query(
    `UPDATE wallet_balances
     SET ${column} = $1,
         total_earned = total_earned + $2,
         total_withdrawn = total_withdrawn + $3,
         updated_at = NOW()
     WHERE id = $4`,
    [next, earned ? delta : 0, withdrawn ? -delta : 0, account.id]
  );
  await trx.query(
    `INSERT INTO wallet_entries
       (user_id, currency, bucket, amount, balance_after, entry_type, ref_type, ref_id, idempotency_key, metadata)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
    [userId, cur, bucket, delta, next, entryType, refType, refId, idempotencyKey,
     metadata ? JSON.stringify(metadata) : null]
  );
  return { applied: true, accountId: account.id, balanceAfter: next };
}

export const creditAvailable = (trx, userId, amount, opts) =>
  postEntry(trx, { ...opts, userId, bucket: 'available', amount: Math.abs(Number(amount)) });
export const creditPending = (trx, userId, amount, opts) =>
  postEntry(trx, { ...opts, userId, bucket: 'pending', amount: Math.abs(Number(amount)) });
export const debitAvailable = (trx, userId, amount, opts) =>
  postEntry(trx, { ...opts, userId, bucket: 'available', amount: -Math.abs(Number(amount)) });

/** Même forme que l'ancien creator_wallets, pour ne pas casser toWalletDTO. */
export async function getWallet(userId, currency = DEFAULT_CURRENCY, client = db) {
  const cur = normalizeCurrency(currency);
  const { rows } = await client.query(
    `SELECT id, balance AS available_balance, pending_balance, total_earned, total_withdrawn,
            currency AS currency_code, updated_at
     FROM wallet_balances WHERE user_id = $1 AND currency = $2`,
    [userId, cur]
  );
  return rows[0] || {
    id: null, available_balance: 0, pending_balance: 0, total_earned: 0,
    total_withdrawn: 0, currency_code: cur, updated_at: null,
  };
}

/** Tous les portefeuilles de l'utilisateur (un par devise). */
export async function getWallets(userId, client = db) {
  const { rows } = await client.query(
    `SELECT id, balance AS available_balance, pending_balance, total_earned, total_withdrawn,
            currency AS currency_code, updated_at
     FROM wallet_balances WHERE user_id = $1 ORDER BY currency`,
    [userId]
  );
  return rows;
}

/**
 * Demande de retrait. La ligne payouts est créée 'pending' et exécutée par
 * payout.worker.js ; le solde est débité ici, sous verrou, une seule fois.
 * `method` = la méthode de paiement déjà vérifiée comme appartenant à userId.
 */
export async function requestWithdrawal(userId, { amount, method, isExpress = false, idempotencyKey, currency = DEFAULT_CURRENCY }) {
  const cur = normalizeCurrency(currency);
  const gross = assertAmount(amount, cur);
  const minimum = minWithdrawal(cur);
  if (gross < minimum) throw new ValidationError(`Montant minimum de retrait : ${minimum} ${cur}`);
  if (!idempotencyKey) throw new ValidationError("En-tête d'idempotence requis");
  if (!method) throw new ValidationError('Méthode de paiement requise');

  return db.systemTransaction(async (trx) => {
    const account = await lockAccount(trx, userId, cur);

    const userRes = await trx.query(`SELECT is_premium, premium_until FROM users WHERE id = $1`, [userId]);
    const u = userRes.rows[0];
    const isPremium = Boolean(u?.is_premium && u?.premium_until && new Date(u.premium_until) > new Date());

    // Points de base : Standard 1,5 % (VIP 0 %) ; Express 3,5 % (VIP 1 %)
    const bps = isExpress ? (isPremium ? 100 : 350) : (isPremium ? 0 : 150);
    const fee = feeOf(gross, bps, cur);
    const net = fromMinor(toMinor(gross, cur) - toMinor(fee, cur), cur);
    if (net <= 0) throw new ValidationError('Montant trop faible après frais');

    const ins = await trx.query(
      `INSERT INTO payouts
         (creator_id, wallet_balance_id, amount, currency_code, payout_method,
          destination_account, is_express, fee_amount, idempotency_key)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
       ON CONFLICT (creator_id, idempotency_key) WHERE idempotency_key IS NOT NULL DO NOTHING
       RETURNING id`,
      [userId, account.id, net, cur, method.type,
       method.mobile_number || method.last_four || 'N/A', Boolean(isExpress), fee, idempotencyKey]
    );

    if (!ins.rows[0]) {
      // Même requête rejouée : on renvoie le résultat existant, sans débiter une 2e fois.
      const prev = await trx.query(
        `SELECT id, amount, fee_amount, is_express, currency_code FROM payouts
         WHERE creator_id = $1 AND idempotency_key = $2`,
        [userId, idempotencyKey]
      );
      const p = prev.rows[0];
      const pc = String(p.currency_code).trim();
      return {
        replayed: true, payoutId: p.id, currency: pc,
        grossAmount: fromMinor(toMinor(p.amount, pc) + toMinor(p.fee_amount, pc), pc),
        netPayout: Number(p.amount), feeAmount: Number(p.fee_amount), isExpress: p.is_express,
      };
    }

    const payoutId = ins.rows[0].id;
    const entry = await debitAvailable(trx, userId, gross, {
      currency: cur, entryType: 'withdrawal', refType: 'payout', refId: payoutId,
      idempotencyKey: `withdraw:${payoutId}`, withdrawn: true,
      metadata: { fee, isExpress: Boolean(isExpress), isPremium },
    });

    await trx.query(
      `INSERT INTO audit_logs (user_id, action, entity_type, entity_id, new_values)
       VALUES ($1, 'wallet.withdraw_requested', 'payout', $2, $3)`,
      [userId, payoutId, JSON.stringify({ gross, fee, net, currency: cur, isExpress: Boolean(isExpress) })]
    );

    return {
      replayed: false, payoutId, currency: cur, grossAmount: gross, netPayout: net, feeAmount: fee,
      isExpress: Boolean(isExpress), balanceAfter: entry.balanceAfter,
    };
  });
}
