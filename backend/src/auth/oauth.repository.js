import { db } from '../config/database.js';

export async function findByProvider(provider, providerId) {
  const { rows } = await db.query(
    `SELECT u.* FROM users u
     JOIN oauth_providers op ON op.user_id = u.id
     WHERE op.provider = $1 AND op.provider_id = $2`,
    [provider, providerId]
  );
  return rows[0] || null;
}

export async function findByEmail(email) {
  const { rows } = await db.query(
    `SELECT id FROM users WHERE LOWER(email) = LOWER($1) AND deleted_at IS NULL`,
    [email]
  );
  return rows[0] || null;
}

export async function linkProvider(userId, provider, providerId) {
  await db.query(
    `INSERT INTO oauth_providers (user_id, provider, provider_id)
     VALUES ($1, $2, $3) ON CONFLICT DO NOTHING`,
    [userId, provider, providerId]
  );
}

export async function createOAuthUser({ username, email, avatarUrl, displayName, provider, providerId }) {
  return db.transaction(async (trx) => {
    const res = await trx.query(`
      INSERT INTO users (username, email, avatar_url, display_name, status, email_verified_at)
      VALUES ($1, $2, $3, $4, 'active', NOW())
      RETURNING id, username, email, display_name, avatar_url, role, status, is_verified, is_creator
    `, [username, email, avatarUrl || null, displayName || username]);

    const u = res.rows[0];
    await trx.query(`INSERT INTO user_profiles (user_id) VALUES ($1)`, [u.id]);
    await trx.query(`INSERT INTO user_settings (user_id) VALUES ($1)`, [u.id]);
    await trx.query(`INSERT INTO coin_balances (user_id) VALUES ($1)`, [u.id]);
    await trx.query(
      `INSERT INTO oauth_providers (user_id, provider, provider_id) VALUES ($1, $2, $3)`,
      [u.id, provider, providerId]
    );
    return u;
  });
}
