import { redis } from '../config/redis.js';
import { AppError, NotFoundError } from '../core/errors/AppError.js';
import * as adminRepo from './admin.repository.js';
import * as authRepo from '../auth/auth.repository.js';

const VALID_REASONS_MAX_LENGTH = 500;

async function revokeAllSessions(userId, bannedStatus) {
  // On ECRIT un marqueur explicite (jamais on supprime) : une absence de clé Redis
  // doit toujours pouvoir signifier "panne Redis", jamais "compte banni".
  // TTL généreux (1h) pour largement couvrir toute durée de vie d'un access token.
  await redis.setex(`session:${userId}`, 3600, JSON.stringify({ status: bannedStatus }));
  // Invalide aussi les refresh tokens en base pour empêcher tout renouvellement
  await authRepo.deactivateAllSessions(userId);
}

export async function banUser(targetUserId, moderatorId, reason) {
  if (reason && reason.length > VALID_REASONS_MAX_LENGTH) {
    throw new AppError('Raison trop longue', 400, 'REASON_TOO_LONG');
  }
  const target = await adminRepo.findUserForModeration(targetUserId);
  if (!target) throw new NotFoundError('Utilisateur introuvable');
  if (['admin', 'superadmin'].includes(target.role)) {
    throw new AppError('Impossible de bannir un administrateur via cette route', 403, 'CANNOT_BAN_ADMIN');
  }

  const updated = await adminRepo.banUser(targetUserId, moderatorId, reason);
  await revokeAllSessions(targetUserId, 'banned');
  return updated;
}

export async function suspendUser(targetUserId, moderatorId, reason) {
  if (reason && reason.length > VALID_REASONS_MAX_LENGTH) {
    throw new AppError('Raison trop longue', 400, 'REASON_TOO_LONG');
  }
  const target = await adminRepo.findUserForModeration(targetUserId);
  if (!target) throw new NotFoundError('Utilisateur introuvable');
  if (['admin', 'superadmin'].includes(target.role)) {
    throw new AppError('Impossible de suspendre un administrateur via cette route', 403, 'CANNOT_SUSPEND_ADMIN');
  }

  const updated = await adminRepo.suspendUser(targetUserId, moderatorId, reason);
  await revokeAllSessions(targetUserId, 'suspended');
  return updated;
}

export async function unbanUser(targetUserId, moderatorId, reason) {
  const target = await adminRepo.findUserForModeration(targetUserId);
  if (!target) throw new NotFoundError('Utilisateur introuvable');

  const updated = await adminRepo.unbanUser(targetUserId, moderatorId, reason);
  // On supprime le marqueur banned/suspended : sans lui, le middleware retombe sur
  // "fait confiance au JWT", ce qui est correct puisque l'utilisateur est de nouveau actif
  await redis.del(`session:${targetUserId}`);
  return updated;
}

export async function getRevenueStats(query = {}) {
  return await adminRepo.fetchRevenueStats(query);
}

export async function getDashboardOverview() {
  return await adminRepo.fetchDashboardOverview();
}
