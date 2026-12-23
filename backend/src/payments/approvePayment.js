// Remplace approvePaymentAndOrder de orderPayment.repository.js.
//  - la commande est verrouillée et son état relu sous verrou ;
//  - seul un paiement 'pending' peut être approuvé (un webhook rejoué ne change plus rien) ;
//  - une commande déjà annulée ou payée ne retient pas l'argent : le paiement passe en
//    'needs_refund' pour être remboursé ;
//  - paid_at est renseigné, et la devise du paiement est celle de la COMMANDE ;
//  - le séquestre retient le montant PAYÉ en entier : la commission est prélevée une seule
//    fois, à la libération (escrowRelease.js), et un remboursement rend bien tout l'argent.
import { db } from '../config/database.js';

export async function approvePaymentAndOrder(payment, order, webhookData, gatewayLabel) {
  return db.transaction(async (trx) => {
    const { rows: [o] } = await trx.query(
      `SELECT id, buyer_id, seller_id, status, total_amount, currency_code
       FROM orders WHERE id = $1 FOR UPDATE`,
      [order.id]
    );
    if (!o) return { alreadyProcessed: true };

    const { rows: updated } = await trx.query(
      `UPDATE payments SET status = 'approved', currency = $3, webhook_data = $1
       WHERE id = $2 AND status = 'pending' RETURNING id`,
      [JSON.stringify(webhookData), payment.id, o.currency_code]
    );
    if (!updated[0]) return { alreadyProcessed: true };

    if (o.status !== 'pending') {
      await trx.query(`UPDATE payments SET status = 'needs_refund' WHERE id = $1`, [payment.id]);
      return { needsRefund: true };
    }

    await trx.query(`UPDATE orders SET status = 'paid', paid_at = NOW(), updated_at = NOW() WHERE id = $1`, [o.id]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'paid', $2)`,
      [o.id, `Paiement confirmé via ${gatewayLabel}`]
    );

    await trx.query(
      `INSERT INTO escrow_holds (order_id, seller_id, buyer_id, amount, status, currency)
       VALUES ($1, $2, $3, $4, 'held', $5)`,
      [o.id, o.seller_id, o.buyer_id, o.total_amount, o.currency_code]
    );

    await trx.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $1, 'order_update', $2, 'order', 'Paiement confirmé', 'Commande payée avec succès')`,
      [o.buyer_id, o.id]
    );
    await trx.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $2, 'sale', $3, 'order', 'Nouvelle vente 🎉', $4)`,
      [o.seller_id, o.buyer_id, o.id, `${o.total_amount} ${o.currency_code}`]
    );
    return { approved: true };
  });
}
