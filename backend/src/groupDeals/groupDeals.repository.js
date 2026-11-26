import { db } from '../config/database.js';

export async function createDeal({ productId, sellerId, originalPrice, price2, price3plus, expiresInHours = 24 }) {
  const res = await db.query(
    `INSERT INTO group_deals (product_id, seller_id, original_price, price_2, price_3plus, expires_at)
     VALUES ($1,$2,$3,$4,$5, NOW() + INTERVAL '1 hour' * $6)
     RETURNING *`,
    [productId, sellerId, originalPrice, price2, price3plus, expiresInHours]
  );
  return res.rows[0];
}

export async function joinDeal(dealId, userId) {
  return db.transaction(async (client) => {
    const deal = await client.query(
      `SELECT * FROM group_deals WHERE id=$1 AND status='open' AND expires_at > NOW() FOR UPDATE`,
      [dealId]
    );
    if (deal.rows.length === 0) throw new Error('Deal introuvable ou expiré');

    const count = await client.query(
      `SELECT COUNT(*) FROM group_deal_participants WHERE deal_id=$1`, [dealId]
    );
    const participants = parseInt(count.rows[0].count, 10);
    const d = deal.rows[0];
    if (participants >= d.max_participants) throw new Error('Deal complet');

    await client.query(
      `INSERT INTO group_deal_participants (deal_id, user_id) VALUES ($1,$2)
       ON CONFLICT DO NOTHING`,
      [dealId, userId]
    );

    const newCount = participants + 1;
    const price = newCount >= 3 ? d.price_3plus : newCount === 2 ? d.price_2 : d.original_price;

    if (newCount >= d.min_participants) {
      await client.query(`UPDATE group_deals SET status='completed' WHERE id=$1`, [dealId]);
    }

    return { deal_id: dealId, participants: newCount, current_price: price, status: newCount >= d.min_participants ? 'completed' : 'open' };
  });
}

export async function getDeal(dealId) {
  const res = await db.query(
    `SELECT gd.*, COUNT(gdp.id)::int AS participants_count
     FROM group_deals gd
     LEFT JOIN group_deal_participants gdp ON gdp.deal_id = gd.id
     WHERE gd.id=$1
     GROUP BY gd.id`,
    [dealId]
  );
  return res.rows[0] || null;
}

export async function getOpenDeals(productId) {
  const res = await db.query(
    `SELECT gd.*, COUNT(gdp.id)::int AS participants_count
     FROM group_deals gd
     LEFT JOIN group_deal_participants gdp ON gdp.deal_id = gd.id
     WHERE gd.product_id=$1 AND gd.status='open' AND gd.expires_at > NOW()
     GROUP BY gd.id
     ORDER BY gd.created_at DESC
     LIMIT 10`,
    [productId]
  );
  return res.rows;
}
