// ============================================================
// ZOVA — src/routes/cart.js
// ============================================================

import express from 'express';
import { db } from '../config/database.js';
import { authenticate } from '../middleware/authenticate.js';

const router = express.Router();

async function getOrCreateCart(userId) {
  const { rows: [cart] } = await db.query('SELECT id FROM carts WHERE user_id = $1', [userId]);
  if (cart) return cart;
  const { rows: [newCart] } = await db.query('INSERT INTO carts (user_id) VALUES ($1) RETURNING id', [userId]);
  return newCart;
}

const CART_QUERY = `
  SELECT
    ci.id AS item_id, ci.quantity, ci.updated_at AS added_at,
    pv.id AS variant_id, pv.size, pv.color, pv.stock,
    p.id AS product_id, p.name AS product_name, p.base_price, p.status AS product_status,
    COALESCE(pv.price, p.base_price) AS unit_price,
    COALESCE(pv.price, p.base_price) * ci.quantity AS subtotal,
    (SELECT url FROM product_images WHERE product_id = p.id AND is_primary = TRUE LIMIT 1) AS image_url
  FROM cart_items ci
  JOIN product_variants pv ON pv.id = ci.variant_id
  JOIN products p ON p.id = pv.product_id
  WHERE ci.cart_id = $1
  ORDER BY ci.updated_at DESC
`;

// GET /api/v1/cart
router.get('/', authenticate, async (req, res) => {
  try {
    const cart = await getOrCreateCart(req.user.id);
    const { rows: items } = await db.query(CART_QUERY, [cart.id]);

    const total = items.reduce((sum, i) => sum + Number(i.subtotal), 0);
    const itemCount = items.reduce((sum, i) => sum + i.quantity, 0);

    res.json({
      cart_id: cart.id,
      items: items.map(item => ({
        ...item,
        stock_warning: item.quantity > item.stock,
        available: item.product_status === 'active' && item.stock > 0,
      })),
      item_count: itemCount,
      total: Number(total.toFixed(2)),
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// POST /api/v1/cart/items
router.post('/items', authenticate, async (req, res) => {
  try {
    const { variant_id, quantity = 1 } = req.body;
    if (!variant_id) return res.status(400).json({ error: 'variant_id requis' });
    if (quantity < 1) return res.status(400).json({ error: 'quantity doit être ≥ 1' });

    const { rows: [variant] } = await db.query(`
      SELECT pv.id, pv.stock, p.status FROM product_variants pv
      JOIN products p ON p.id = pv.product_id WHERE pv.id = $1
    `, [variant_id]);

    if (!variant) return res.status(404).json({ error: 'Variante introuvable' });
    if (variant.status !== 'active') return res.status(400).json({ error: 'Produit non disponible' });
    if (variant.stock < quantity) return res.status(400).json({ error: `Stock insuffisant (disponible : ${variant.stock})` });

    const cart = await getOrCreateCart(req.user.id);

    const { rows: [item] } = await db.query(`
      INSERT INTO cart_items (cart_id, variant_id, quantity)
      VALUES ($1, $2, $3)
      ON CONFLICT (cart_id, variant_id)
      DO UPDATE SET quantity = LEAST(cart_items.quantity + EXCLUDED.quantity, $4), updated_at = NOW()
      RETURNING *
    `, [cart.id, variant_id, quantity, variant.stock]);

    await db.query('UPDATE carts SET updated_at = NOW() WHERE id = $1', [cart.id]);
    res.status(201).json(item);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// PUT /api/v1/cart/items/:id
router.put('/items/:id', authenticate, async (req, res) => {
  try {
    const { quantity } = req.body;
    if (!quantity || quantity < 1) return res.status(400).json({ error: 'quantity doit être ≥ 1' });

    const { rows: [item] } = await db.query(`
      SELECT ci.*, pv.stock FROM cart_items ci
      JOIN carts c ON c.id = ci.cart_id
      JOIN product_variants pv ON pv.id = ci.variant_id
      WHERE ci.id = $1 AND c.user_id = $2
    `, [req.params.id, req.user.id]);

    if (!item) return res.status(404).json({ error: 'Article introuvable' });
    if (quantity > item.stock) return res.status(400).json({ error: `Stock insuffisant (disponible : ${item.stock})` });

    const { rows: [updated] } = await db.query(
      'UPDATE cart_items SET quantity = $1, updated_at = NOW() WHERE id = $2 RETURNING *',
      [quantity, item.id]
    );
    res.json(updated);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// DELETE /api/v1/cart/items/:id
router.delete('/items/:id', authenticate, async (req, res) => {
  try {
    const { rowCount } = await db.query(`
      DELETE FROM cart_items WHERE id = $1
      AND cart_id = (SELECT id FROM carts WHERE user_id = $2)
    `, [req.params.id, req.user.id]);

    if (!rowCount) return res.status(404).json({ error: 'Article introuvable' });
    res.json({ message: 'Article supprimé du panier' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// DELETE /api/v1/cart
router.delete('/', authenticate, async (req, res) => {
  try {
    await db.query(`
      DELETE FROM cart_items WHERE cart_id = (SELECT id FROM carts WHERE user_id = $1)
    `, [req.user.id]);
    res.json({ message: 'Panier vidé' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

export default router;