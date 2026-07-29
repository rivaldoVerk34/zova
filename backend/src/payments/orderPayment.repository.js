import { db } from '../config/database.js';

export async function findOrderForPayment(orderId, buyerId) {
  const { rows } = await db.query(
    `SELECT id, buyer_id, seller_id, status, total_amount, currency_code FROM orders WHERE id = $1 AND buyer_id = $2`,
    [orderId, buyerId]
  );
  return rows[0] || null;
}

export async function findOrderById(orderId) {
  const { rows } = await db.query(`SELECT * FROM orders WHERE id = $1`, [orderId]);
  return rows[0] || null;
}

export async function findApprovedPayment(orderId) {
  const { rows } = await db.query(
    `SELECT id FROM payments WHERE order_id = $1 AND status = 'approved'`,
    [orderId]
  );
  return rows[0] || null;
}

export async function findUserContact(userId) {
  const { rows } = await db.query(
    `SELECT display_name, email, phone_number FROM users WHERE id = $1`,
    [userId]
  );
  return rows[0] || null;
}

export async function insertPayment(orderId, provider, method, amount, reference, checkoutUrl) {
  const { rows } = await db.query(`
    INSERT INTO payments (order_id, provider, method, amount, reference, checkout_url)
    VALUES ($1,$2,$3,$4,$5,$6) RETURNING *
  `, [orderId, provider, method || null, amount, reference, checkoutUrl]);
  return rows[0];
}

export async function findPaymentsForOrder(orderId) {
  const { rows } = await db.query(
    `SELECT * FROM payments WHERE order_id = $1 ORDER BY created_at DESC`,
    [orderId]
  );
  return rows;
}

export async function findPaymentByReference(reference) {
  const { rows } = await db.query(`SELECT * FROM payments WHERE reference = $1`, [reference]);
  return rows[0] || null;
}

export async function approvePaymentAndOrder(payment, order, webhookData, gatewayLabel) {
  return db.transaction(async (trx) => {
    const { rows: updated } = await trx.query(
      `UPDATE payments SET status = 'approved', webhook_data = $1
       WHERE id = $2 AND status != 'approved'
       RETURNING *`,
      [JSON.stringify(webhookData), payment.id]
    );

    if (updated.length === 0) {
      // Paiement déjà traité par un appel concurrent (webhook dupliqué/retry réseau) — on n'y touche plus
      return { alreadyProcessed: true };
    }

    await trx.query(`UPDATE orders SET status = 'paid' WHERE id = $1`, [order.id]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'paid', $2)`,
      [order.id, `Paiement confirmé via ${gatewayLabel}`]
    );

    const sellerAmount = (parseFloat(order.total_amount) * 0.70).toFixed(2);
    await trx.query(`
      INSERT INTO creator_wallets (user_id, pending_balance, total_earned)
      VALUES ($1, $2, $2)
      ON CONFLICT (user_id) DO UPDATE SET
        pending_balance = creator_wallets.pending_balance + $2,
        total_earned    = creator_wallets.total_earned + $2,
        updated_at      = NOW()
    `, [order.seller_id, sellerAmount]);

    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1,$1,'order_update',$2,'order','Paiement confirmé','Commande payée avec succès')
    `, [order.buyer_id, order.id]);

    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1,$2,'sale',$3,'order','Nouvelle vente 🎉',$4)
    `, [order.seller_id, order.buyer_id, order.id, `${order.total_amount} ${order.currency_code}`]);
  });
}

export async function declinePayment(paymentId, webhookData) {
  await db.query(
    `UPDATE payments SET status = 'declined', webhook_data = $1 WHERE id = $2`,
    [JSON.stringify(webhookData), paymentId]
  );
}
