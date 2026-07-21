import * as trustRepo from './trust.repository.js';
import { toTrustScoreDTO } from './trust.mapper.js';
import { ValidationError } from '../core/errors/AppError.js';

export async function getTrustScore(sellerId) {
  const row = await trustRepo.findTrustScoreBySellerId(sellerId);
  return toTrustScoreDTO(row);
}

export async function submitReview(sellerId, buyerId, data) {
  const { rating } = data;
  if (!rating || rating < 1 || rating > 5) {
    throw new ValidationError('Note entre 1 et 5 requise');
  }
  await trustRepo.insertReview(sellerId, buyerId, data);
  await trustRepo.recalculateTrustScore(sellerId);
}
