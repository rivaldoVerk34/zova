import { db } from '../config/database.js';
import { ValidationError, AppError } from '../core/errors/AppError.js';

const GOLD_PRICE = 9900;

export async function subscribeGold(sellerId) {
  return db.transaction(async (client) => {
    // Vérifier le solde du wallet
    const wallet = await client.query(
      `SELECT balance FROM wallets WHERE user_id=$1 FOR UPDATE`, [sellerId]
    );
    if (!wallet.rows[0] || wallet.rows[0].balance < GOLD_PRICE) {
      throw new ValidationError(`Solde insuffisant. L'abonnement Vendeur Or coûte ${GOLD_PRICE} FCFA.`);
    }
    // Débiter
    await client.query(
      `UPDATE wallets SET balance = balance - $1 WHERE user_id=$2`, [GOLD_PRICE, sellerId]
    );
    // Upsert subscription
    const sub = await client.query(
      `INSERT INTO seller_subscriptions (seller_id, plan, price_fcfa, started_at, next_billing_at, status)
       VALUES ($1,'gold',$2,NOW(),NOW() + INTERVAL '30 days','active')
       ON CONFLICT (seller_id) DO UPDATE 
       SET status='active', started_at=NOW(), next_billing_at=NOW()+INTERVAL '30 days', price_fcfa=$2
       RETURNING *`,
      [sellerId, GOLD_PRICE]
    );
    // Revenue plateforme
    await client.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
       VALUES ('seller_gold_sub', $1, $2, 'XOF', jsonb_build_object('description', 'Abonnement Vendeur Certifié Or'::text))`,
      [sub.rows[0].id, GOLD_PRICE]
    );
    // Badge: marquer le user comme vendeur certifié
    await client.query(
      `UPDATE users SET is_verified_seller=true WHERE id=$1`, [sellerId]
    );
    return sub.rows[0];
  });
}

export async function getSellerStatus(sellerId) {
  const res = await db.query(
    `SELECT ss.*, u.is_verified_seller 
     FROM seller_subscriptions ss
     JOIN users u ON u.id=ss.seller_id
     WHERE ss.seller_id=$1`, [sellerId]
  );
  return res.rows[0] || null;
}
