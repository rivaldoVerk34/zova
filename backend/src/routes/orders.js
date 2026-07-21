// ============================================================
// ZOVA — src/routes/orders.js
// ============================================================

import express from 'express';
import { db } from '../config/database.js';
import { authenticate } from '../middleware/authenticate.js';

const router = express.Router();

// POST /api/v1/orders
router.post('/', authenticate, async (req, res) => {
  try {
    const { shipping_address, note } = req.body;
    if (!shipping_address?.name || !shipping_address?.phone || !shipping_address?.address) {
      return res.status(400).json({ error: 'Adresse de livraison incomplète' });
    }

    const { rows: [cart] } = await db.query('SELECT id FROM carts WHERE user_id = $1', [req.user.id]);
    if (!cart) return res.status(400).json({ error: 'Panier introuvable' });

    const { rows: items } = await db.query(`
      SELECT ci.quantity, ci.variant_id, pv.stock, pv.size, pv.color, pv.sku,
        COALESCE(pv.price, p.base_price) AS unit_price,
        p.name AS product_name, p.status AS product_status
      FROM cart_items ci
      JOIN product_variants pv ON pv.id = ci.variant_id
      JOIN products p ON p.id = pv.product_id
      WHERE ci.cart_id = $1
    `, [cart.id]);

    if (!items.length) return res.status(400).json({ error: 'Le panier est vide' });

    const errors = [];
    for (const item of items) {
      if (item.product_status !== 'active') errors.push(`"${item.product_name}" n'est plus disponible`);
      else if (item.quantity > item.stock) errors.push(`Stock insuffisant pour "${item.product_name}" (dispo: ${item.stock})`);
    }
    if (errors.length) return res.status(400).json({ error: errors.join(', ') });

    const total = items.reduce((sum, i) => sum + Number(i.unit_price) * i.quantity, 0);

    const { rows: [order] } = await db.query(`
      INSERT INTO orders (user_id, total, shipping_address, note)
      VALUES ($1, $2, $3, $4) RETURNING *
    `, [req.user.id, total.toFixed(2), JSON.stringify(shipping_address), note || null]);

    for (const item of items) {
      const subtotal = Number(item.unit_price) * item.quantity;
      await db.query(`
        INSERT INTO order_items (order_id, variant_id, product_name, variant_info, unit_price, quantity, subtotal)
        VALUES ($1, $2, $3, $4, $5, $6, $7)
      `, [order.id, item.variant_id, item.product_name,
          JSON.stringify({ size: item.size, color: item.color, sku: item.sku }),
          item.unit_price, item.quantity, subtotal.toFixed(2)]);

      await db.query('UPDATE product_variants SET stock = stock - $1 WHERE id = $2', [item.quantity, item.variant_id]);
    }

    await db.query(`
      INSERT INTO order_status_history (order_id, status, created_by, note)
      VALUES ($1, 'pending', $2, 'Commande créée')
    `, [order.id, req.user.id]);

    await db.query('DELETE FROM cart_items WHERE cart_id = $1', [cart.id]);

    res.status(201).json({ ...order, items });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// GET /api/v1/orders
router.get('/', authenticate, async (req, res) => {
  try {
    const { status, page = 1, limit = 10 } = req.query;
    const conditions = ['o.user_id = $1'];
    const params = [req.user.id];
    let idx = 2;

    if (status) { conditions.push(`o.status = $${idx++}`); params.push(status); }
    const offset = (Math.max(1, Number(page)) - 1) * Math.min(20, Number(limit));
    params.push(Math.min(20, Number(limit)), offset);

    const { rows } = await db.query(`
      SELECT o.id, o.status, o.total, o.created_at, o.updated_at, o.shipping_address,
        COUNT(oi.id) AS item_count, COUNT(*) OVER() AS total_count
      FROM orders o
      LEFT JOIN order_items oi ON oi.order_id = o.id
      WHERE ${conditions.join(' AND ')}
      GROUP BY o.id
      ORDER BY o.created_at DESC
      LIMIT $${idx++} OFFSET $${idx}
    `, params);

    res.json({
      data: rows.map(({ total_count, ...r }) => r),
      meta: { total: Number(rows[0]?.total_count ?? 0), page: Number(page), limit: Number(limit) },
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// GET /api/v1/orders/:id
router.get('/:id', authenticate, async (req, res) => {
  try {
    const { rows: [order] } = await db.query(
      'SELECT * FROM orders WHERE id = $1 AND user_id = $2',
      [req.params.id, req.user.id]
    );
    if (!order) return res.status(404).json({ error: 'Commande introuvable' });

    const [{ rows: items }, { rows: history }] = await Promise.all([
      db.query('SELECT * FROM order_items WHERE order_id = $1 ORDER BY created_at', [order.id]),
      db.query('SELECT * FROM order_status_history WHERE order_id = $1 ORDER BY created_at', [order.id]),
    ]);

    res.json({ ...order, items, history });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// PUT /api/v1/orders/:id/status
router.put('/:id/status', authenticate, async (req, res) => {
  try {
    const { status, note } = req.body;
    const validStatuses = ['pending', 'paid', 'processing', 'shipped', 'delivered', 'cancelled', 'refunded'];
    if (!validStatuses.includes(status)) return res.status(400).json({ error: 'Statut invalide' });

    const { rows: [order] } = await db.query('SELECT * FROM orders WHERE id = $1', [req.params.id]);
    if (!order) return res.status(404).json({ error: 'Commande introuvable' });

    if (order.user_id !== req.user.id) return res.status(403).json({ error: 'Accès refusé' });
    if (status !== 'cancelled' || order.status !== 'pending') return res.status(403).json({ error: 'Action non autorisée' });

    if (status === 'cancelled') {
      const { rows: items } = await db.query('SELECT variant_id, quantity FROM order_items WHERE order_id = $1', [order.id]);
      for (const item of items) {
        await db.query('UPDATE product_variants SET stock = stock + $1 WHERE id = $2', [item.quantity, item.variant_id]);
      }
    }

    const { rows: [updated] } = await db.query('UPDATE orders SET status = $1 WHERE id = $2 RETURNING *', [status, order.id]);
    await db.query(`INSERT INTO order_status_history (order_id, status, created_by, note) VALUES ($1, $2, $3, $4)`,
      [order.id, status, req.user.id, note || null]);

    res.json(updated);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// DELETE /api/v1/orders/:id
router.delete('/:id', authenticate, async (req, res) => {
  try {
    const { rows: [order] } = await db.query(
      'SELECT * FROM orders WHERE id = $1 AND user_id = $2',
      [req.params.id, req.user.id]
    );
    if (!order) return res.status(404).json({ error: 'Commande introuvable' });
    if (order.status !== 'pending') return res.status(400).json({ error: 'Seules les commandes en attente peuvent être annulées' });

    const { rows: items } = await db.query('SELECT variant_id, quantity FROM order_items WHERE order_id = $1', [order.id]);
    for (const item of items) {
      await db.query('UPDATE product_variants SET stock = stock + $1 WHERE id = $2', [item.quantity, item.variant_id]);
    }

    await db.query("UPDATE orders SET status = 'cancelled' WHERE id = $1", [order.id]);
    await db.query(`INSERT INTO order_status_history (order_id, status, created_by, note) VALUES ($1, 'cancelled', $2, 'Annulée par l''acheteur')`,
      [order.id, req.user.id]);

    res.json({ message: 'Commande annulée' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

export default router;