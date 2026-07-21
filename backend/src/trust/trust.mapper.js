export function toTrustScoreDTO(row) {
  if (!row) {
    return { score: 0, badge: 'new', totalReviews: 0, deliveryRate: 0, reviews: [] };
  }
  return {
    score: Number(row.score) || 0,
    badge: row.badge,
    totalReviews: Number(row.total_reviews) || 0,
    deliveryRate: Number(row.delivery_rate) || 0,
    reviews: (row.reviews || []).map(toReviewDTO),
  };
}

export function toReviewDTO(r) {
  return {
    rating: Number(r.rating),
    comment: r.comment,
    deliveryRating: Number(r.delivery_rating),
    productQuality: Number(r.product_quality),
    communication: Number(r.communication),
    createdAt: r.created_at,
    buyerUsername: r.buyer_username,
  };
}
