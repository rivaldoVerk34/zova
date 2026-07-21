import * as reviewsRepo from './reviews.repository.js';
import { toReviewDTO, toDistributionDTO } from './reviews.mapper.js';
import { NotFoundError, ValidationError, ForbiddenError } from '../core/errors/AppError.js';

export async function listByProduct(productId, query) {
  const limit  = Math.min(50, Number(query.limit) || 10);
  const page   = Math.max(1, Number(query.page) || 1);
  const offset = (page - 1) * limit;

  const rows = await reviewsRepo.findByProduct(productId, {
    limit, offset, sort: query.sort || 'recent', verifiedOnly: query.verifiedOnly,
  });
  const dist = await reviewsRepo.getDistribution(productId);

  const total = rows[0]?.total_count ?? 0;

  return {
    data: rows.map(({ total_count, ...r }) => toReviewDTO(r)),
    distribution: toDistributionDTO(dist),
    meta: { total: Number(total), page, limit },
  };
}

export async function createReview(productId, userId, data) {
  const existing = await reviewsRepo.findExistingByUser(productId, userId);
  if (existing) throw new ValidationError('Tu as déjà laissé un avis sur ce produit');

  const verifiedOrder = await reviewsRepo.findVerifiedOrder(userId, productId);

  const review = await reviewsRepo.insertReview({
    productId,
    userId,
    orderId: verifiedOrder?.id || null,
    rating: data.rating,
    title: data.title || null,
    body: data.body || null,
    mediaUrls: data.mediaUrls || [],
    isVerified: !!verifiedOrder,
  });

  await reviewsRepo.recomputeProductRating(productId);

  return toReviewDTO(review);
}

export async function replyToReview(reviewId, sellerId, reply) {
  const review = await reviewsRepo.findByIdWithSeller(reviewId);
  if (!review) throw new NotFoundError('Avis introuvable');
  if (review.seller_id !== sellerId) throw new ForbiddenError('Seul le vendeur peut répondre');

  const updated = await reviewsRepo.addSellerReply(reviewId, reply);
  return toReviewDTO(updated);
}

export async function voteHelpful(reviewId) {
  const updated = await reviewsRepo.incrementHelpful(reviewId);
  if (!updated) throw new NotFoundError('Avis introuvable');
  return { id: updated.id, helpfulCount: Number(updated.helpful_count) };
}
