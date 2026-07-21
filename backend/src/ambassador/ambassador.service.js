import * as ambassadorRepo from './ambassador.repository.js';
import {
  toAmbassadorProfileDTO,
  toLeaderboardEntryDTO,
} from './ambassador.mapper.js';
import { NotFoundError, ValidationError } from '../core/errors/AppError.js';

export async function getMyProfile(userId, username) {
  let stats = await ambassadorRepo.findStatsByUserId(userId);

  if (!stats) {
    const code = await ambassadorRepo.generateReferralCode(username);
    stats = await ambassadorRepo.createStats(userId, code);
  }

  const [commissions, referrals] = await Promise.all([
    ambassadorRepo.findRecentCommissions(userId),
    ambassadorRepo.findRecentReferrals(userId),
  ]);

  return toAmbassadorProfileDTO(stats, commissions, referrals);
}

export async function useReferralCode(userId, code) {
  const ambassador = await ambassadorRepo.findStatsByReferralCode(code);
  if (!ambassador) throw new NotFoundError('Code invalide');
  if (ambassador.user_id === userId) {
    throw new ValidationError('Tu ne peux pas utiliser ton propre code');
  }

  const existing = await ambassadorRepo.findReferralByReferredId(userId);
  if (existing) throw new ValidationError('Tu as déjà utilisé un code de parrainage');

  await ambassadorRepo.insertReferral(ambassador.user_id, userId, code);
  await ambassadorRepo.incrementReferralCounters(ambassador.user_id);
  await ambassadorRepo.recalculateTier(ambassador.user_id);
}

export async function getLeaderboard() {
  const rows = await ambassadorRepo.findLeaderboard();
  return rows.map(toLeaderboardEntryDTO);
}
