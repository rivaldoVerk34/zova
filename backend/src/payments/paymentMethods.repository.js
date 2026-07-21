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
    FROM creator_wallets WHERE user_id = $1
  `, [userId]);
  return rows[0] || null;
}

export async function findRawWallet(userId) {
  const { rows } = await db.query(`SELECT * FROM creator_wallets WHERE user_id = $1`, [userId]);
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

export async function processWithdrawal(userId, walletId, amount, currencyCode, method) {
  return db.transaction(async (trx) => {
    await trx.query(
      `UPDATE creator_wallets SET available_balance = available_balance - $1, total_withdrawn = total_withdrawn + $1, updated_at = NOW() WHERE user_id = $2`,
      [amount, userId]
    );
    await trx.query(`
      INSERT INTO payouts (creator_id, wallet_id, amount, currency_code, status, payout_method, destination_account)
      VALUES ($1,$2,$3,$4,'pending',$5,$6)
    `, [userId, walletId, amount, currencyCode, method.type, method.mobile_number || method.last_four || 'N/A']);
    await trx.query(
      `INSERT INTO audit_logs (user_id,action,entity_type,entity_id) VALUES ($1,'wallet.withdraw_requested','user',$1)`,
      [userId]
    );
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
