import { db } from '../config/database.js';

export async function findConflictingUser(username, email, phoneNumber) {
  const { rows } = await db.query(`
    SELECT id FROM users
    WHERE LOWER(username) = LOWER($1)
       OR (email IS NOT NULL AND LOWER(email) = LOWER($2))
       OR (phone_number IS NOT NULL AND phone_number = $3)
    LIMIT 1
  `, [username, email || '', phoneNumber || '']);
  return rows[0] || null;
}

export async function createUserWithProfile(data) {
  const { username, email, phoneNumber, passwordHash, countryCode, languageCode } = data;
  return db.transaction(async (trx) => {
    const res = await trx.query(`
      INSERT INTO users
        (username, email, phone_number, password_hash, country_code, language_code, status)
      VALUES ($1, $2, $3, $4, $5, $6, 'pending_verification')
      RETURNING id, username, email, phone_number, role, status, created_at
    `, [username, email || null, phoneNumber || null, passwordHash, countryCode || 'BJ', languageCode || 'fr']);

    const u = res.rows[0];
    await trx.query(`INSERT INTO user_profiles (user_id) VALUES ($1)`, [u.id]);
    await trx.query(`INSERT INTO user_settings (user_id) VALUES ($1)`, [u.id]);
    await trx.query(`INSERT INTO coin_balances (user_id) VALUES ($1)`, [u.id]);
    return u;
  });
}

export async function findUserByIdentifier(identifier) {
  const { rows } = await db.query(`
    SELECT id, username, email, phone_number, password_hash,
           role, status, email_verified_at, phone_verified_at
    FROM users
    WHERE (LOWER(email) = LOWER($1) OR phone_number = $1)
      AND deleted_at IS NULL
    LIMIT 1
  `, [identifier]);
  return rows[0] || null;
}

export async function logFailedLogin(ip, identifier) {
  await db.query(`
    INSERT INTO security_events (event_type, severity, ip_address, details)
    VALUES ('login_failed', 'warning', $1, $2)
  `, [ip || null, JSON.stringify({ identifier: identifier?.slice(0, 3) + '***' })]);
}

export async function activateUser(userId) {
  await db.query(`UPDATE users SET status = 'active' WHERE id = $1`, [userId]);
}

export async function createSession(userId, tokenHash, deviceInfo, expiresAt) {
  await db.query(`
    INSERT INTO auth_sessions
      (user_id, refresh_token, device_id, device_name, device_type, ip_address, user_agent, expires_at)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
  `, [
    userId, tokenHash,
    deviceInfo?.deviceId   || null,
    deviceInfo?.deviceName || null,
    deviceInfo?.deviceType || 'unknown',
    deviceInfo?.ip         || null,
    deviceInfo?.userAgent  || null,
    expiresAt,
  ]);
}

export async function touchLastLogin(userId) {
  await db.query(`UPDATE users SET last_login_at = NOW(), login_count = login_count + 1 WHERE id = $1`, [userId]);
}

export async function findActiveSessions(userId) {
  const { rows } = await db.query(`
    SELECT s.id, s.refresh_token, u.id as uid, u.role, u.username, u.status
    FROM auth_sessions s
    JOIN users u ON u.id = s.user_id
    WHERE s.user_id = $1 AND s.is_active = TRUE AND s.expires_at > NOW()
  `, [userId]);
  return rows;
}

export async function rotateSessionToken(sessionId, newHash) {
  await db.query(`UPDATE auth_sessions SET refresh_token = $1, last_used_at = NOW() WHERE id = $2`, [newHash, sessionId]);
}

export async function deactivateAllSessions(userId) {
  await db.query(`UPDATE auth_sessions SET is_active = FALSE WHERE user_id = $1`, [userId]);
}

export async function deactivateLatestSession(userId) {
  await db.query(`
    UPDATE auth_sessions SET is_active = FALSE
    WHERE user_id = $1 AND last_used_at = (
      SELECT MAX(last_used_at) FROM auth_sessions WHERE user_id = $1 AND is_active = TRUE
    )
  `, [userId]);
}

export async function findUserPasswordHash(userId) {
  const { rows } = await db.query(`SELECT password_hash FROM users WHERE id = $1`, [userId]);
  return rows[0] || null;
}

export async function updatePassword(userId, hash) {
  await db.query(`UPDATE users SET password_hash = $1, updated_at = NOW() WHERE id = $2`, [hash, userId]);
}

export async function insertAuditLog(userId, action, ip = null) {
  await db.query(`
    INSERT INTO audit_logs (user_id, action, entity_type, entity_id, ip_address)
    VALUES ($1, $2, 'user', $1, $3)
  `, [userId, action, ip]);
}

export async function invalidateOldOtps(identifier, purpose) {
  await db.query(`UPDATE otp_codes SET is_used = TRUE WHERE identifier = $1 AND purpose = $2 AND is_used = FALSE`, [identifier, purpose]);
}

export async function insertOtp(userId, identifier, codeHash, purpose, expiresAt) {
  await db.query(`
    INSERT INTO otp_codes (user_id, identifier, code_hash, purpose, expires_at)
    VALUES ($1, $2, $3, $4, $5)
  `, [userId || null, identifier, codeHash, purpose, expiresAt]);
}

export async function findLatestOtp(identifier, purpose) {
  const { rows } = await db.query(`
    SELECT id, user_id, code_hash, attempts, max_attempts, expires_at
    FROM otp_codes
    WHERE identifier = $1 AND purpose = $2 AND is_used = FALSE
    ORDER BY created_at DESC LIMIT 1
  `, [identifier, purpose]);
  return rows[0] || null;
}

export async function incrementOtpAttempts(otpId) {
  await db.query(`UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1`, [otpId]);
}

export async function markOtpUsed(otpId) {
  await db.query(`UPDATE otp_codes SET is_used = TRUE, used_at = NOW() WHERE id = $1`, [otpId]);
}

export async function markIdentifierVerified(userId, identifier) {
  const field = identifier.includes('@') ? 'email_verified_at' : 'phone_verified_at';
  await db.query(`UPDATE users SET ${field} = NOW(), status = 'active' WHERE id = $1`, [userId]);
}

export async function findMeProfile(userId) {
  const { rows } = await db.query(`
    SELECT u.id, u.username, u.email, u.phone_number, u.display_name,
           u.avatar_url, u.bio, u.role, u.status, u.is_verified,
           u.is_creator, u.country_code, u.created_at,
           p.followers_count::int, p.following_count::int, p.videos_count, p.total_likes::int
    FROM users u
    LEFT JOIN user_profiles p ON p.user_id = u.id
    WHERE u.id = $1 AND u.deleted_at IS NULL
  `, [userId]);
  return rows[0] || null;
}

export async function findSessionsList(userId) {
  const { rows } = await db.query(`
    SELECT id, device_name, device_type, ip_address, last_used_at, created_at
    FROM auth_sessions
    WHERE user_id = $1 AND is_active = TRUE AND expires_at > NOW()
    ORDER BY last_used_at DESC
  `, [userId]);
  return rows;
}

export async function upsertDeviceToken(userId, token, platform) {
  await db.query(`
    INSERT INTO device_tokens (user_id, token, platform, updated_at)
    VALUES ($1, $2, $3, NOW())
    ON CONFLICT (user_id, token) DO UPDATE SET updated_at = NOW(), platform = $3
  `, [userId, token, platform || 'android']);
}

export async function createDeviceTokensTable() {
  await db.query(`
    CREATE TABLE IF NOT EXISTS device_tokens (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      token TEXT NOT NULL,
      platform VARCHAR(20) DEFAULT 'android',
      created_at TIMESTAMPTZ DEFAULT NOW(),
      updated_at TIMESTAMPTZ DEFAULT NOW(),
      UNIQUE(user_id, token)
    )
  `);
}

export async function findUserByEmail(email) {
  const { rows } = await db.query(
    `SELECT id FROM users WHERE LOWER(email) = LOWER($1) AND deleted_at IS NULL`,
    [email]
  );
  return rows[0] || null;
}

// Garde uniquement les N sessions actives les plus récentes par utilisateur ;
// désactive les plus anciennes au-delà de cette limite. Empêche l'accumulation
// illimitée de sessions (bug client en boucle, tests répétés, abus).
export async function enforceSessionLimit(userId, maxSessions = 10) {
  await db.query(`
    UPDATE auth_sessions SET is_active = FALSE
    WHERE user_id = $1 AND is_active = TRUE AND id NOT IN (
      SELECT id FROM auth_sessions
      WHERE user_id = $1 AND is_active = TRUE
      ORDER BY last_used_at DESC
      LIMIT $2
    )
  `, [userId, maxSessions]);
}
