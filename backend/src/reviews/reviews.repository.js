import { db } from '../config/database.js';

const SORT_MAP = {
  recent: 'created_at DESC',
  helpful: 'helpful_count DESC, created_at DESC',
  rating_high: 'rating DESC, created_at DESC',
  rating_low: 'rating ASC, created_at DESC',
};

export async function findByProduct(productId, { limit, offset, sort, verifiedOnly }) {
  const conditions = ['product_id = $1', 'is_hidden = FALSE'];
  const params = [productId];

  if (verifiedOnly === 'true') conditions.push('is_verified_purchase = TRUE');

  const orderBy = SORT_MAP[sort] || SORT_MAP.recent;
  params.push(limit, offset);

  const { rows } = await db.query(`
    SELECT r.id, r.rating, r.title, r.body, r.media_urls, r.helpful_count,
      r.is_verified_purchase, r.seller_reply, r.seller_replied_at, r.created_at,
      u.username, u.avatar_url,
      COUNT(*) OVER() AS total_count
    FROM reviews r
    LEFT JOIN users u ON u.id = r.user_id
    WHERE ${conditions.join(' AND ')}
    ORDER BY ${orderBy}
    LIMIT $2 OFFSET $3
  `, params);

  return rows;
}

export async function getDistribution(productId) {
  const { rows: [dist] } = await db.query(`
    SELECT
      COUNT(*) FILTER (WHERE rating = 5) AS five,
      COUNT(*) FILTER (WHERE rating = 4) AS four,
      COUNT(*) FILTER (WHERE rating = 3) AS three,
      COUNT(*) FILTER (WHERE rating = 2) AS two,
      COUNT(*) FILTER (WHERE rating = 1) AS one
    FROM reviews WHERE product_id = $1 AND is_hidden = FALSE
  `, [productId]);
  return dist;
}

export async function findExistingByUser(productId, userId) {
  const { rows: [existing] } = await db.query(
    'SELECT id FROM reviews WHERE product_id = $1 AND user_id = $2',
    [productId, userId]
  );
  return existing || null;
}

export async function findVerifiedOrder(userId, productId) {
  const { rows: [order] } = await db.query(`
    SELECT o.id FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.buyer_id = $1 AND oi.product_id = $2 AND o.delivered_at IS NOT NULL
    LIMIT 1
  `, [userId, productId]);
  return order || null;
}

export async function insertReview(data) {
  const { productId, userId, orderId, rating, title, body, mediaUrls, isVerified } = data;
  const { rows: [review] } = await db.query(`
    INSERT INTO reviews (product_id, user_id, order_id, rating, title, body, media_urls, is_verified_purchase)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
    RETURNING *
  `, [productId, userId, orderId, rating, title, body, JSON.stringify(mediaUrls), isVerified]);
  return review;
}

export async function recomputeProductRating(productId) {
  const { rows } = await db.query(`
    SELECT COUNT(*) AS count, COALESCE(AVG(rating), 0) AS avg
    FROM reviews WHERE product_id = $1 AND is_hidden = FALSE
  `, [productId]);
  const { count, avg } = rows[0];
  await db.query(
    `UPDATE products SET review_count = $1, average_rating = $2 WHERE id = $3`,
    [Number(count), Number(avg).toFixed(2), productId]
  );
}

export async function findByIdWithSeller(reviewId) {
  const { rows: [review] } = await db.query(`
    SELECT r.id, p.seller_id
    FROM reviews r JOIN products p ON p.id = r.product_id
    WHERE r.id = $1
  `, [reviewId]);
  return review || null;
}

export async function addSellerReply(reviewId, reply) {
  const { rows: [updated] } = await db.query(
    `UPDATE reviews SET seller_reply = $1, seller_replied_at = NOW() WHERE id = $2 RETURNING *`,
    [reply, reviewId]
  );
  return updated;
}

export async function incrementHelpful(reviewId) {
  const { rows: [updated] } = await db.query(
    'UPDATE reviews SET helpful_count = helpful_count + 1 WHERE id = $1 RETURNING id, helpful_count',
    [reviewId]
  );
  return updated || null;
}
