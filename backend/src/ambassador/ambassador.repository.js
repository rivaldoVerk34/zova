import { db } from '../config/database.js';

export async function findStatsByUserId(userId) {
  const { rows } = await db.query('SELECT * FROM ambassador_stats WHERE user_id = $1', [userId]);
  return rows[0] || null;
}

export async function generateReferralCode(username) {
  const { rows } = await db.query('SELECT generate_referral_code($1) as code', [username]);
  return rows[0].code;
}

export async function createStats(userId, referralCode) {
  const { rows } = await db.query(
    `INSERT INTO ambassador_stats (user_id, referral_code) VALUES ($1,$2) RETURNING *`,
    [userId, referralCode]
  );
  return rows[0];
}

export async function findRecentCommissions(ambassadorId, limit = 10) {
  const { rows } = await db.query(`
    SELECT ac.*, u.username as referred_username
    FROM ambassador_commissions ac
    JOIN users u ON u.id = ac.referred_user_id
    WHERE ac.ambassador_id = $1
    ORDER BY ac.created_at DESC LIMIT $2
  `, [ambassadorId, limit]);
  return rows;
}

export async function findRecentReferrals(referrerId, limit = 20) {
  const { rows } = await db.query(`
    SELECT r.*, u.username as referred_username, u.created_at as joined_at
    FROM referrals r
    JOIN users u ON u.id = r.referred_id
    WHERE r.referrer_id = $1
    ORDER BY r.created_at DESC LIMIT $2
  `, [referrerId, limit]);
  return rows;
}

export async function findStatsByReferralCode(code) {
  const { rows } = await db.query(
    'SELECT * FROM ambassador_stats WHERE UPPER(referral_code) = UPPER($1)',
    [code]
  );
  return rows[0] || null;
}

export async function findReferralByReferredId(referredId) {
  const { rows } = await db.query('SELECT id FROM referrals WHERE referred_id = $1', [referredId]);
  return rows[0] || null;
}

export async function insertReferral(referrerId, referredId, code) {
  await db.query(`
    INSERT INTO referrals (referrer_id, referred_id, referral_code, status, activated_at)
    VALUES ($1,$2,$3,'active',NOW())
  `, [referrerId, referredId, code]);
}

export async function incrementReferralCounters(ambassadorUserId) {
  await db.query(`
    UPDATE ambassador_stats SET total_referrals = total_referrals + 1, active_referrals = active_referrals + 1, updated_at = NOW()
    WHERE user_id = $1
  `, [ambassadorUserId]);
}

export async function recalculateTier(ambassadorUserId) {
  await db.query('SELECT update_ambassador_tier($1)', [ambassadorUserId]);
}

export async function findLeaderboard(limit = 20) {
  const { rows } = await db.query(`
    SELECT as2.referral_code, as2.tier, as2.total_referrals, as2.total_commission,
           u.username, u.id as user_id
    FROM ambassador_stats as2
    JOIN users u ON u.id = as2.user_id
    ORDER BY as2.total_commission DESC, as2.total_referrals DESC
    LIMIT $1
  `, [limit]);
  return rows;
}
