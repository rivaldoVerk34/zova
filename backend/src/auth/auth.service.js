import bcrypt from 'bcryptjs';
import crypto from 'crypto';
import { redis } from '../config/redis.js';
import { AppError } from '../core/errors/AppError.js';
import * as authRepo from './auth.repository.js';
import { generateTokens, verifyRefreshToken } from './auth.tokens.js';
import { toAuthUserDTO } from './auth.mapper.js';

const BCRYPT_ROUNDS   = 12;

// Un refresh token est déjà signé et à haute entropie (pas un mot de passe humain) :
// bcrypt le tronquerait silencieusement à 72 octets. SHA-256 est rapide et non tronqué.
function hashRefreshToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}
const OTP_TTL_SECONDS = 300;

export { generateTokens };

export async function register({ username, email, phoneNumber, password, countryCode, languageCode }) {
  const existing = await authRepo.findConflictingUser(username, email, phoneNumber);
  if (existing) {
    throw new AppError('Ce username, email ou téléphone est déjà utilisé', 409, 'DUPLICATE_USER');
  }

  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);
  const user = await authRepo.createUserWithProfile({ username, email, phoneNumber, passwordHash, countryCode, languageCode });

  const identifier = email || phoneNumber;
  const channel    = email ? 'email' : 'sms';
  const otpResult  = await sendOTP(user.id, identifier, channel, 'verify_account');

  await authRepo.insertAuditLog(user.id, 'user.register');

  return {
    user: { id: user.id, username: user.username, email: user.email },
    message: otpResult.message,
    otpChannel: channel,
  };
}

export async function login({ identifier, password, deviceInfo }) {
  const user = await authRepo.findUserByIdentifier(identifier);

  const hash    = user?.password_hash || '$2b$12$invalidhashfortimingreasons000000';
  const isValid = await bcrypt.compare(password, hash);

  if (!user || !isValid) {
    await authRepo.logFailedLogin(deviceInfo?.ip, identifier);
    throw new AppError('Identifiants incorrects', 401, 'INVALID_CREDENTIALS');
  }

  if (user.status === 'banned')    throw new AppError('Compte banni', 403, 'BANNED');
  if (user.status === 'suspended') throw new AppError('Compte suspendu', 403, 'SUSPENDED');

  if (user.status === 'pending_verification') {
    const verified = user.email_verified_at || user.phone_verified_at;
    if (!verified) {
      throw new AppError('Compte non vérifié. Vérifie tes emails.', 403, 'UNVERIFIED');
    }
    await authRepo.activateUser(user.id);
    user.status = 'active';
  }

  const tokens = generateTokens(user);

  const tokenHash = hashRefreshToken(tokens.refreshToken);
  const expiresAt = new Date(Date.now() + 30 * 24 * 3600 * 1000);
  await authRepo.createSession(user.id, tokenHash, deviceInfo, expiresAt);
  await authRepo.enforceSessionLimit(user.id);

  await authRepo.touchLastLogin(user.id);
  await redis.setex(`session:${user.id}`, 1800, JSON.stringify({ id: user.id, role: user.role }));
  await authRepo.insertAuditLog(user.id, 'user.login', deviceInfo?.ip);

  return {
    user: toAuthUserDTO(user),
    accessToken:  tokens.accessToken,
    refreshToken: tokens.refreshToken,
    expiresIn:    900,
  };
}

export async function refreshTokens({ refreshToken }) {
  let decoded;
  try {
    decoded = verifyRefreshToken(refreshToken);
  } catch {
    throw new AppError('Refresh token invalide ou expiré', 401, 'INVALID_REFRESH');
  }

  const sessions = await authRepo.findActiveSessions(decoded.id);

  const incomingHash = hashRefreshToken(refreshToken);
  const matched = sessions.find(s => s.refresh_token === incomingHash) || null;
  if (!matched) throw new AppError('Session invalide', 401, 'SESSION_INVALID');
  if (matched.status !== 'active') throw new AppError('Compte inactif', 403, 'INACTIVE');

  const tokens  = generateTokens({ id: matched.uid, role: matched.role, username: matched.username });
  const newHash = hashRefreshToken(tokens.refreshToken);
  await authRepo.rotateSessionToken(matched.id, newHash);

  return { accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, expiresIn: 900 };
}

export async function logout({ userId, allDevices }) {
  if (allDevices) {
    await authRepo.deactivateAllSessions(userId);
  } else {
    await authRepo.deactivateLatestSession(userId);
  }
  await redis.del(`session:${userId}`);
  await authRepo.insertAuditLog(userId, 'user.logout');
}

export async function sendOTP(userId, identifier, channel, purpose) {
  const rlKey    = `otp_rl:${identifier}:${purpose}`;
  const attempts = await redis.incr(rlKey);
  if (attempts === 1) await redis.expire(rlKey, 900);
  if (attempts > 3) throw new AppError('Trop de demandes OTP. Réessaie dans 15 minutes.', 429, 'OTP_RATE_LIMIT');

  const code      = Math.floor(100000 + Math.random() * 900000).toString();
  const codeHash  = await bcrypt.hash(code, 8);
  const expiresAt = new Date(Date.now() + OTP_TTL_SECONDS * 1000);

  await authRepo.invalidateOldOtps(identifier, purpose);
  await authRepo.insertOtp(userId, identifier, codeHash, purpose, expiresAt);

  const { sendOTP: sendOTPEmail } = await import('../common/otp.service.js');
  await sendOTPEmail({ identifier, code, channel, purpose });

  return { message: `Code envoyé à ${identifier}`, expiresIn: OTP_TTL_SECONDS };
}

export async function verifyOTP({ identifier, code, purpose }) {
  const otp = await authRepo.findLatestOtp(identifier, purpose);
  if (!otp) throw new AppError('Code inexistant ou déjà utilisé', 400, 'OTP_NOT_FOUND');
  if (new Date() > new Date(otp.expires_at)) throw new AppError('Code expiré', 400, 'OTP_EXPIRED');
  if (otp.attempts >= otp.max_attempts) throw new AppError('Trop de tentatives', 429, 'OTP_MAX_ATTEMPTS');

  await authRepo.incrementOtpAttempts(otp.id);

  const isValid = await bcrypt.compare(code, otp.code_hash);
  if (!isValid) throw new AppError('Code incorrect', 400, 'OTP_INVALID');

  await authRepo.markOtpUsed(otp.id);

  if (purpose === 'reset_password') {
    await redis.setex(`pwd_reset_verified:${identifier}`, 600, '1');
  }

  if (otp.user_id && purpose === 'verify_account') {
    await authRepo.markIdentifierVerified(otp.user_id, identifier);
  }

  return { verified: true, userId: otp.user_id };
}

export async function changePassword({ userId, currentPassword, newPassword }) {
  const user = await authRepo.findUserPasswordHash(userId);
  if (!user) throw new AppError('Utilisateur introuvable', 404, 'NOT_FOUND');

  const isValid = await bcrypt.compare(currentPassword, user.password_hash);
  if (!isValid) throw new AppError('Mot de passe actuel incorrect', 400, 'WRONG_PASSWORD');

  const newHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
  await authRepo.updatePassword(userId, newHash);
  await authRepo.deactivateAllSessions(userId);
  await redis.del(`session:${userId}`);
  await authRepo.insertAuditLog(userId, 'user.password_changed');

  return { message: 'Mot de passe modifié. Reconnecte-toi sur tous tes appareils.' };
}

export async function resetPasswordWithOtp({ identifier, newPassword }) {
  const verified = await redis.get(`pwd_reset_verified:${identifier}`);
  if (!verified) {
    throw new AppError("Veuillez d'abord vérifier votre code OTP", 400, 'OTP_NOT_VERIFIED');
  }
  await redis.del(`pwd_reset_verified:${identifier}`);

  const user = await authRepo.findUserByEmail(identifier);
  if (!user) throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');

  const newHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
  await authRepo.updatePassword(user.id, newHash);

  return { message: 'Mot de passe réinitialisé avec succès' };
}

export async function getMe(userId) {
  const row = await authRepo.findMeProfile(userId);
  if (!row) throw new AppError('Utilisateur introuvable', 404, 'NOT_FOUND');
  return row;
}

export async function getSessions(userId) {
  return authRepo.findSessionsList(userId);
}

export async function saveDeviceToken(userId, token, platform) {
  if (!token) throw new AppError('Token requis', 400, 'MISSING_TOKEN');
  try {
    await authRepo.upsertDeviceToken(userId, token, platform);
  } catch (err) {
    if (err.code === '42P01') {
      await authRepo.createDeviceTokensTable();
      await authRepo.upsertDeviceToken(userId, token, platform);
    } else {
      throw err;
    }
  }
}
