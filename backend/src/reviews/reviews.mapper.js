export function toReviewDTO(r) {
  return {
    id: r.id,
    rating: r.rating,
    title: r.title,
    body: r.body,
    mediaUrls: r.media_urls,
    helpfulCount: Number(r.helpful_count) || 0,
    isVerifiedPurchase: r.is_verified_purchase,
    sellerReply: r.seller_reply,
    sellerRepliedAt: r.seller_replied_at,
    createdAt: r.created_at,
    username: r.username,
    avatarUrl: r.avatar_url,
  };
}

export function toDistributionDTO(dist) {
  return {
    five: Number(dist.five) || 0,
    four: Number(dist.four) || 0,
    three: Number(dist.three) || 0,
    two: Number(dist.two) || 0,
    one: Number(dist.one) || 0,
  };
}
