import { db } from '../config/database.js';
import { redis } from '../config/redis.js';

export async function findMethodsByUser(userId) {
  const { rows } = await db.query(`
    SELECT id, type, last_four, card_brand, mobile_number, mobile_provider,
           wallet_address, crypto_network, country_code, currency_code,
           is_default, is_verified, expires_at, created_at
    FROM payment_methods
    WHERE user_id = $1
    ORDER BY is_default DESC, created_at DESC
  `, [userId]);
  return rows;
}

export async function insertCardMethod(userId, { stripePmId, lastFour, cardBrand, countryCode, isDefault }) {
  const { rows } = await db.query(`
    INSERT INTO payment_methods
      (user_id, type, stripe_pm_id, last_four, card_brand, country_code, is_default)
    VALUES ($1, 'card', $2, $3, $4, $5, $6)
    RETURNING id, type, last_four, card_brand, is_default, created_at
  `, [userId, stripePmId, lastFour, cardBrand, countryCode, isDefault]);
  return rows[0];
}

export async function resetDefaultMethods(userId) {
  await db.query(`UPDATE payment_methods SET is_default = FALSE WHERE user_id = $1`, [userId]);
}

export async function insertMobileMoneyMethod(userId, { mobileNumber, mobileProvider, countryCode, isDefault }) {
  const { rows } = await db.query(`
    INSERT INTO payment_methods
      (user_id, type, mobile_number, mobile_provider, country_code, is_default, is_verified)
    VALUES ($1, 'mobile_money', $2, $3, $4, $5, FALSE)
    ON CONFLICT DO NOTHING
    RETURNING id, type, mobile_number, mobile_provider, country_code, is_default, is_verified
  `, [userId, mobileNumber, mobileProvider, countryCode || 'BJ', isDefault || false]);
  return rows[0];
}

export async function deleteMethod(id, userId) {
  const { rowCount } = await db.query(
    `DELETE FROM payment_methods WHERE id = $1 AND user_id = $2`,
    [id, userId]
  );
  return rowCount > 0;
}

export async function findWallet(userId) {
  const { rows } = await db.query(`
    SELECT available_balance, pending_balance, total_earned, total_withdrawn, currency_code, updated_at
    FROM (SELECT id, user_id, balance AS available_balance, pending_balance, total_earned, total_withdrawn, currency AS currency_code, updated_at FROM wallet_balances WHERE currency = 'XOF') w WHERE user_id = $1
  `, [userId]);
  return rows[0] || null;
}

export async function findRawWallet(userId) {
  const { rows } = await db.query(`SELECT * FROM (SELECT id, user_id, balance AS available_balance, pending_balance, total_earned, total_withdrawn, currency AS currency_code, updated_at FROM wallet_balances WHERE currency = 'XOF') w WHERE user_id = $1`, [userId]);
  return rows[0] || null;
}

export async function findRecentTransactions(userId, limit = 10) {
  const { rows } = await db.query(`
    SELECT reference_number, type, amount, currency_code, status, gateway_name, created_at
    FROM transactions WHERE user_id = $1
    ORDER BY created_at DESC LIMIT $2
  `, [userId, limit]);
  return rows;
}

export async function findTransactionsFiltered(userId, { type, status, limit, offset }) {
  const conditions = ['user_id = $1'];
  const params = [userId];
  let idx = 2;

  if (type) { conditions.push(`type = $${idx++}`); params.push(type); }
  if (status) { conditions.push(`status = $${idx++}`); params.push(status); }
  params.push(limit, offset);

  const { rows } = await db.query(`
    SELECT id, reference_number, type, amount, currency_code, status,
      gateway_name, gateway_ref, failure_reason, processed_at, created_at,
      COUNT(*) OVER() AS total_count
    FROM transactions
    WHERE ${conditions.join(' AND ')}
    ORDER BY created_at DESC
    LIMIT $${idx++} OFFSET $${idx}
  `, params);
  return rows;
}

export async function findMethodById(id, userId) {
  const { rows } = await db.query(`SELECT * FROM payment_methods WHERE id = $1 AND user_id = $2`, [id, userId]);
  return rows[0] || null;
}

// Verrou de ligne + revérification du solde À L'INTÉRIEUR de la transaction :
// la vérification faite plus haut dans le service (avant l'appel) est juste un
// premier filtre pour l'UX, elle ne protège PAS contre deux retraits simultanés.
// Seule cette revérification sous verrou empêche un solde de passer en négatif.
export async function processWithdrawal(userId, walletId, amount, currencyCode, method, isExpress = false) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT available_balance FROM (SELECT id, user_id, balance AS available_balance, pending_balance, total_earned, total_withdrawn, currency AS currency_code, updated_at FROM wallet_balances WHERE currency = 'XOF') w WHERE user_id = $1 FOR UPDATE`,
      [userId]
    );
    if (!rows[0] || parseFloat(rows[0].available_balance) < parseFloat(amount)) {
      const err = new Error('Solde insuffisant');
      err.status = 402;
      err.code = 'INSUFFICIENT_BALANCE';
      throw err;
    }

    // Vérifier si l'utilisateur est membre VIP Gold
    const userRes = await trx.query(
      `SELECT is_premium, premium_until FROM users WHERE id = $1`,
      [userId]
    );
    const isPremium = Boolean(
      userRes.rows[0]?.is_premium &&
      userRes.rows[0]?.premium_until &&
      new Date(userRes.rows[0].premium_until) > new Date()
    );

    // Taux de commission :
    // Standard : 1.5% (0% pour VIP)
    // Express (< 60s) : 3.5% (1.0% pour VIP)
    const feeRate = isExpress ? (isPremium ? 0.01 : 0.035) : (isPremium ? 0.0 : 0.015);
    const feeAmount = Math.round(parseFloat(amount) * feeRate * 100) / 100;
    const netPayout = Math.max(0, parseFloat(amount) - feeAmount);

    await trx.query(
      `UPDATE creator_wallets SET available_balance = available_balance - $1, total_withdrawn = total_withdrawn + $1, updated_at = NOW() WHERE user_id = $2`,
      [amount, userId]
    );
    await trx.query(`
      INSERT INTO payouts (creator_id, wallet_id, amount, currency_code, status, payout_method, destination_account, is_express, fee_amount)
      VALUES ($1,$2,$3,$4,'pending',$5,$6,$7,$8)
    `, [userId, walletId, netPayout, currencyCode, method.type, method.mobile_number || method.last_four || 'N/A', isExpress, feeAmount]);

    // Enregistrer les frais dans platform_revenues
    if (feeAmount > 0) {
      const source = isExpress ? 'withdrawal_fee_express' : 'withdrawal_fee';
      await trx.query(
        `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
         VALUES ($1, $2, $3, $4, $5)`,
        [source, userId, feeAmount, currencyCode || 'XOF', JSON.stringify({ grossAmount: amount, feeRate, isExpress, isPremium })]
      );
    }

    await trx.query(
      `INSERT INTO audit_logs (user_id,action,entity_type,entity_id) VALUES ($1,'wallet.withdraw_requested','user',$1)`,
      [userId]
    );

    return { netPayout, feeAmount, isExpress };
  });
}

export async function findCachedCoinPackages() {
  const cached = await redis.get('coin:packages');
  return cached ? JSON.parse(cached) : null;
}

export async function findActiveCoinPackages() {
  const { rows } = await db.query(`SELECT * FROM coin_packages WHERE is_active = TRUE ORDER BY sort_order`);
  return rows;
}

export async function cacheCoinPackages(rows) {
  await redis.setex('coin:packages', 3600, JSON.stringify(rows));
}

export async function findCoinBalance(userId) {
  const { rows } = await db.query(
    `SELECT balance, total_purchased, total_spent FROM coin_balances WHERE user_id = $1`,
    [userId]
  );
  return rows[0] || { balance: 0, total_purchased: 0, total_spent: 0 };
}

export async function findCoinPackageById(id) {
  const { rows } = await db.query(
    `SELECT * FROM coin_packages WHERE id = $1 AND is_active = TRUE`,
    [id]
  );
  return rows[0] || null;
}

export async function findUserContact(userId) {
  const { rows } = await db.query(
    `SELECT display_name, email, phone_number FROM users WHERE id = $1`,
    [userId]
  );
  return rows[0] || null;
}

export async function insertCoinTransaction({ userId, reference, amount, currencyCode, gatewayName, metadata }) {
  const { rows } = await db.query(`
    INSERT INTO transactions 
    (user_id, reference_number, type, amount, currency_code, status, gateway_name, gateway_response)
    VALUES ($1, $2, 'coin_purchase', $3, $4, 'pending', $5, $6)
    RETURNING *
  `, [
    userId,
    reference,
    amount,
    currencyCode,
    gatewayName,
    JSON.stringify(metadata),
  ]);
  return rows[0];
}
