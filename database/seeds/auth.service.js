// ============================================================
// ZOVA — Service d'authentification
// Bcrypt + JWT + OTP + OAuth2
// ============================================================

import bcrypt       from 'bcryptjs';
import jwt          from 'jsonwebtoken';
import speakeasy    from 'speakeasy';
import { db }       from '../config/database.js';
import { redis }    from '../config/redis.js';
import { sendOTP }  from '../common/otp.service.js';
import { AppError } from '../middleware/errorHandler.js';
import { logAudit } from '../common/audit.service.js';

const BCRYPT_ROUNDS   = 12;
const ACCESS_TTL      = '15m';
const REFRESH_TTL     = '30d';
const OTP_TTL_SECONDS = 300;   // 5 minutes
const MAX_OTP_ATTEMPTS = 5;

// ============================================================
// GÉNÉRATION DE TOKENS JWT
// ============================================================

export function generateTokens(user) {
  const payload = {
    id:   user.id,
    role: user.role,
    v:    1,            // version — pour invalider tous les tokens si besoin
  };

  const accessToken = jwt.sign(payload, process.env.JWT_PRIVATE_KEY, {
    algorithm: 'RS256',
    expiresIn: ACCESS_TTL,
    issuer:    'zova.app',
    audience:  'zova-users',
  });

  const refreshToken = jwt.sign(
    { id: user.id, type: 'refresh' },
    process.env.JWT_REFRESH_SECRET,
    { expiresIn: REFRESH_TTL }
  );

  return { accessToken, refreshToken };
}

export function verifyAccessToken(token) {
  return jwt.verify(token, process.env.JWT_PUBLIC_KEY, {
    algorithms: ['RS256'],
    issuer:     'zova.app',
    audience:   'zova-users',
  });
}

// ============================================================
// INSCRIPTION
// ============================================================

export async function register({ username, email, phoneNumber, password, countryCode, languageCode, deviceInfo }) {
  // 1. Vérifier que l'username/email/phone n'existe pas déjà
  const existing = await db.query(`
    SELECT id FROM users
    WHERE LOWER(username) = LOWER($1)
       OR (email IS NOT NULL AND LOWER(email) = LOWER($2))
       OR (phone_number IS NOT NULL AND phone_number = $3)
    LIMIT 1
  `, [username, email || '', phoneNumber || '']);

  if (existing.rows.length > 0) {
    throw new AppError('Ce username, email ou numéro est déjà utilisé', 409, 'DUPLICATE_USER');
  }

  // 2. Hasher le mot de passe avec bcrypt (cost 12)
  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

  // 3. Créer l'utilisateur en transaction
  const result = await db.transaction(async (trx) => {
    // Créer l'utilisateur
    const userRes = await trx.query(`
      INSERT INTO users (username, email, phone_number, password_hash, country_code, language_code, status)
      VALUES ($1, $2, $3, $4, $5, $6, 'pending_verification')
      RETURNING id, username, email, phone_number, role, status, created_at
    `, [username, email || null, phoneNumber || null, passwordHash, countryCode || 'BJ', languageCode || 'fr']);

    const user = userRes.rows[0];

    // Créer le profil vide
    await trx.query(`INSERT INTO user_profiles (user_id) VALUES ($1)`, [user.id]);

    // Créer les paramètres par défaut
    await trx.query(`INSERT INTO user_settings (user_id) VALUES ($1)`, [user.id]);

    // Créer le solde de pièces
    await trx.query(`INSERT INTO coin_balances (user_id) VALUES ($1)`, [user.id]);

    return user;
  });

  // 4. Envoyer OTP de vérification
  const identifier = email || phoneNumber;
  const channel    = email ? 'email' : 'sms';
  await sendVerificationOTP(result.id, identifier, channel, 'verify_account');

  // 5. Log d'audit
  await logAudit({ action: 'user.register', entityType: 'user', entityId: result.id, ipAddress: deviceInfo?.ip });

  return {
    user: {
      id:       result.id,
      username: result.username,
      email:    result.email,
    },
    message: `Code de vérification envoyé par ${channel}`,
  };
}

// ============================================================
// CONNEXION
// ============================================================

export async function login({ identifier, password, deviceInfo }) {
  // 1. Trouver l'utilisateur (par email ou téléphone)
  const userRes = await db.query(`
    SELECT id, username, email, phone_number, password_hash, role, status,
           is_verified, email_verified_at, phone_verified_at
    FROM users
    WHERE (LOWER(email) = LOWER($1) OR phone_number = $1)
      AND deleted_at IS NULL
    LIMIT 1
  `, [identifier]);

  const user = userRes.rows[0];

  // 2. Vérification timing-safe (on compare même si user inexistant pour éviter timing attack)
  const dummyHash = '$2b$12$invalidhashtopreventtimingattack';
  const isValid   = user
    ? await bcrypt.compare(password, user.password_hash)
    : await bcrypt.compare(password, dummyHash).then(() => false);

  if (!user || !isValid) {
    // Log la tentative échouée
    await logSecurityEvent({
      type:      'login_failed',
      severity:  'warning',
      userId:    user?.id,
      ip:        deviceInfo?.ip,
      details:   { identifier: identifier.replace(/(.{2}).+(@.+)/, '$1***$2') },
    });
    throw new AppError('Identifiants incorrects', 401, 'INVALID_CREDENTIALS');
  }

  // 3. Vérifier le statut
  if (user.status === 'banned')    throw new AppError('Compte banni', 403, 'ACCOUNT_BANNED');
  if (user.status === 'suspended') throw new AppError('Compte suspendu', 403, 'ACCOUNT_SUSPENDED');
  if (user.status === 'pending_verification') {
    const verified = user.email_verified_at || user.phone_verified_at;
    if (!verified) throw new AppError('Compte non vérifié. Vérifie tes emails.', 403, 'UNVERIFIED');
  }

  // 4. Générer les tokens
  const tokens = generateTokens(user);

  // 5. Sauvegarder la session
  const expiresAt = new Date(Date.now() + 30 * 24 * 3600 * 1000);
  const tokenHash = await bcrypt.hash(tokens.refreshToken, 8); // hash léger pour stockage

  await db.query(`
    INSERT INTO auth_sessions
      (user_id, refresh_token, device_id, device_name, device_type, os_version, app_version, ip_address, user_agent, expires_at)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
  `, [
    user.id, tokenHash,
    deviceInfo?.deviceId, deviceInfo?.deviceName, deviceInfo?.deviceType,
    deviceInfo?.osVersion, deviceInfo?.appVersion,
    deviceInfo?.ip, deviceInfo?.userAgent, expiresAt,
  ]);

  // 6. Mettre à jour last_login
  await db.query(`
    UPDATE users SET last_login_at = NOW(), last_login_ip = $1, login_count = login_count + 1
    WHERE id = $2
  `, [deviceInfo?.ip, user.id]);

  // 7. Mettre en cache Redis (pour validation rapide sans DB)
  await redis.setex(`session:${user.id}`, 30 * 24 * 3600, JSON.stringify({
    id:   user.id,
    role: user.role,
  }));

  await logAudit({ action: 'user.login', entityType: 'user', entityId: user.id, ipAddress: deviceInfo?.ip });

  return {
    user: {
      id:         user.id,
      username:   user.username,
      email:      user.email,
      role:       user.role,
    },
    accessToken:  tokens.accessToken,
    refreshToken: tokens.refreshToken,
    expiresIn:    900, // 15 minutes en secondes
  };
}

// ============================================================
// REFRESH TOKEN
// ============================================================

export async function refreshTokens({ refreshToken, deviceInfo }) {
  let decoded;
  try {
    decoded = jwt.verify(refreshToken, process.env.JWT_REFRESH_SECRET);
  } catch {
    throw new AppError('Token invalide ou expiré', 401, 'INVALID_REFRESH_TOKEN');
  }

  // Vérifier que la session existe en DB
  const sessionRes = await db.query(`
    SELECT s.id, s.refresh_token, u.id as user_id, u.role, u.status
    FROM auth_sessions s
    JOIN users u ON u.id = s.user_id
    WHERE s.user_id = $1 AND s.is_active = TRUE AND s.expires_at > NOW()
  `, [decoded.id]);

  const session = sessionRes.rows.find(s => bcrypt.compareSync(refreshToken, s.refresh_token));
  if (!session) throw new AppError('Session invalide', 401, 'SESSION_INVALID');
  if (session.status !== 'active') throw new AppError('Compte inactif', 403, 'ACCOUNT_INACTIVE');

  // Rotation du refresh token (sécurité)
  const newTokens  = generateTokens({ id: session.user_id, role: session.role });
  const newHash    = await bcrypt.hash(newTokens.refreshToken, 8);

  await db.query(`
    UPDATE auth_sessions
    SET refresh_token = $1, last_used_at = NOW()
    WHERE id = $2
  `, [newHash, session.id]);

  return {
    accessToken:  newTokens.accessToken,
    refreshToken: newTokens.refreshToken,
    expiresIn:    900,
  };
}

// ============================================================
// DÉCONNEXION
// ============================================================

export async function logout({ userId, refreshToken, allDevices = false }) {
  if (allDevices) {
    await db.query(`UPDATE auth_sessions SET is_active = FALSE WHERE user_id = $1`, [userId]);
    await redis.del(`session:${userId}`);
  } else if (refreshToken) {
    const sessions = await db.query(`
      SELECT id, refresh_token FROM auth_sessions WHERE user_id = $1 AND is_active = TRUE
    `, [userId]);
    for (const s of sessions.rows) {
      if (bcrypt.compareSync(refreshToken, s.refresh_token)) {
        await db.query(`UPDATE auth_sessions SET is_active = FALSE WHERE id = $1`, [s.id]);
        break;
      }
    }
  }

  await logAudit({ action: 'user.logout', entityType: 'user', entityId: userId });
}

// ============================================================
// ENVOI OTP
// ============================================================

export async function sendVerificationOTP(userId, identifier, channel, purpose) {
  // Rate limiting — max 3 OTP par 15 minutes
  const rateLimitKey = `otp_rate:${identifier}:${purpose}`;
  const attempts     = await redis.incr(rateLimitKey);
  if (attempts === 1) await redis.expire(rateLimitKey, 900);
  if (attempts > 3)   throw new AppError('Trop de demandes. Réessaie dans 15 minutes.', 429, 'OTP_RATE_LIMIT');

  // Générer un code à 6 chiffres
  const code     = Math.floor(100000 + Math.random() * 900000).toString();
  const codeHash = await bcrypt.hash(code, 8);
  const expiresAt = new Date(Date.now() + OTP_TTL_SECONDS * 1000);

  // Invalider les anciens OTPs
  await db.query(`
    UPDATE otp_codes SET is_used = TRUE
    WHERE identifier = $1 AND purpose = $2 AND is_used = FALSE
  `, [identifier, purpose]);

  // Créer le nouvel OTP
  await db.query(`
    INSERT INTO otp_codes (user_id, identifier, code_hash, purpose, expires_at)
    VALUES ($1, $2, $3, $4, $5)
  `, [userId || null, identifier, codeHash, purpose, expiresAt]);

  // Envoyer par email ou SMS
  await sendOTP({ identifier, code, channel, purpose });

  return { message: `Code envoyé à ${identifier}`, expiresIn: OTP_TTL_SECONDS };
}

// ============================================================
// VÉRIFICATION OTP
// ============================================================

export async function verifyOTP({ identifier, code, purpose }) {
  const otpRes = await db.query(`
    SELECT id, user_id, code_hash, attempts, max_attempts, expires_at
    FROM otp_codes
    WHERE identifier = $1 AND purpose = $2 AND is_used = FALSE
    ORDER BY created_at DESC LIMIT 1
  `, [identifier, purpose]);

  const otp = otpRes.rows[0];

  if (!otp)                             throw new AppError('Code inexistant ou déjà utilisé', 400, 'OTP_NOT_FOUND');
  if (new Date() > otp.expires_at)      throw new AppError('Code expiré', 400, 'OTP_EXPIRED');
  if (otp.attempts >= otp.max_attempts) throw new AppError('Trop de tentatives', 429, 'OTP_MAX_ATTEMPTS');

  // Incrémenter les tentatives
  await db.query(`UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1`, [otp.id]);

  const isValid = await bcrypt.compare(code, otp.code_hash);
  if (!isValid) throw new AppError('Code incorrect', 400, 'OTP_INVALID');

  // Marquer comme utilisé
  await db.query(`UPDATE otp_codes SET is_used = TRUE, used_at = NOW() WHERE id = $1`, [otp.id]);

  // Mettre à jour le statut de l'utilisateur
  if (otp.user_id) {
    if (purpose === 'verify_account') {
      const field = identifier.includes('@') ? 'email_verified_at' : 'phone_verified_at';
      await db.query(`
        UPDATE users SET ${field} = NOW(), status = 'active' WHERE id = $1
      `, [otp.user_id]);
    }
  }

  return { verified: true, userId: otp.user_id };
}

// ============================================================
// CHANGEMENT DE MOT DE PASSE
// ============================================================

export async function changePassword({ userId, currentPassword, newPassword }) {
  const userRes = await db.query(`SELECT password_hash FROM users WHERE id = $1`, [userId]);
  const user    = userRes.rows[0];

  if (!user) throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');

  const isValid = await bcrypt.compare(currentPassword, user.password_hash);
  if (!isValid)  throw new AppError('Mot de passe actuel incorrect', 400, 'WRONG_PASSWORD');

  const newHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);

  await db.query(`UPDATE users SET password_hash = $1, updated_at = NOW() WHERE id = $2`, [newHash, userId]);

  // Invalider toutes les sessions (sécurité)
  await db.query(`UPDATE auth_sessions SET is_active = FALSE WHERE user_id = $1`, [userId]);
  await redis.del(`session:${userId}`);

  await logAudit({ action: 'user.password_changed', entityType: 'user', entityId: userId });

  return { message: 'Mot de passe modifié. Reconnecte-toi.' };
}

// ============================================================
// HELPER SÉCURITÉ
// ============================================================

async function logSecurityEvent({ type, severity, userId, ip, details }) {
  await db.query(`
    INSERT INTO security_events (event_type, severity, user_id, ip_address, details)
    VALUES ($1, $2, $3, $4, $5)
  `, [type, severity, userId || null, ip || null, JSON.stringify(details)]);
}
