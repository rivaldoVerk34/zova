import { db } from '../config/database.js';

export async function findTrustScoreBySellerId(sellerId) {
  const { rows } = await db.query(`
    SELECT ts.*,
      (SELECT json_agg(r ORDER BY r.created_at DESC) FROM (
        SELECT sr.rating, sr.comment, sr.delivery_rating, sr.product_quality,
               sr.communication, sr.created_at, u.username as buyer_username
        FROM seller_reviews sr
        JOIN users u ON u.id = sr.buyer_id
        WHERE sr.seller_id = $1
        ORDER BY sr.created_at DESC LIMIT 10
      ) r) as reviews
    FROM seller_trust_scores ts WHERE ts.seller_id = $1
  `, [sellerId]);
  return rows[0] || null;
}

// Vérifie que orderId appartient bien à buyerId ET concerne bien sellerId, et
// que la commande est dans un état permettant un avis (livrée). Sans ce contrôle,
// n'importe qui pourrait poster un avis sur n'importe quel vendeur sans avoir
// jamais acheté, ce qui compromet l'intégrité du score de confiance public.
export async function findEligibleOrderForReview(orderId, buyerId, sellerId) {
  const { rows } = await db.query(
    `SELECT id FROM orders WHERE id = $1 AND buyer_id = $2 AND seller_id = $3 AND status = 'delivered'`,
    [orderId, buyerId, sellerId]
  );
  return rows[0] || null;
}

export async function findExistingReviewForOrder(orderId, buyerId) {
  const { rows } = await db.query(
    `SELECT id FROM seller_reviews WHERE order_id = $1 AND buyer_id = $2`,
    [orderId, buyerId]
  );
  return rows[0] || null;
}

export async function insertReview(sellerId, buyerId, data) {
  const { orderId, rating, comment, deliveryRating, productQuality, communication } = data;
  await db.query(`
    INSERT INTO seller_reviews (seller_id, buyer_id, order_id, rating, comment, delivery_rating, product_quality, communication)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8)
  `, [sellerId, buyerId, orderId || null, rating, comment, deliveryRating, productQuality, communication]);
}

export async function recalculateTrustScore(sellerId) {
  await db.query('SELECT calculate_trust_score($1)', [sellerId]);
}
