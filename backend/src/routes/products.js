// ============================================================
// ZOVA — src/routes/products.js
// ============================================================

import express from 'express';
import multer from 'multer';
import { Readable } from 'stream';
import { db } from '../config/database.js';
import { authenticate } from '../middleware/authenticate.js';
import cloudinary from '../config/cloudinary.js';

const router = express.Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) cb(null, true);
    else cb(new Error('Seules les images sont acceptées'), false);
  },
});

function uploadToCloudinary(buffer, folder) {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder, resource_type: 'image' },
      (err, result) => (err ? reject(err) : resolve(result))
    );
    Readable.from(buffer).pipe(stream);
  });
}

async function assertOwner(productId, userId) {
  const { rows } = await db.query(
    "SELECT seller_id FROM products WHERE id = $1 AND status != 'deleted'",
    [productId]
  );
  if (!rows.length) return { error: 'Produit introuvable', status: 404 };
  if (rows[0].seller_id !== userId) return { error: 'Accès refusé', status: 403 };
  return { ok: true };
}

// GET /api/v1/products
router.get('/', async (req, res) => {
  try {
    const { category, search, minPrice, maxPrice, page = 1, limit = 20, sort = 'created_at_desc' } = req.query;
    const conditions = ["p.status = 'active'"];
    const params = [];
    let idx = 1;

    if (category) { conditions.push(`p.category_id = $${idx++}`); params.push(category); }
    if (search) { conditions.push(`(p.title ILIKE $${idx} OR p.description ILIKE $${idx})`); params.push(`%${search}%`); idx++; }
    if (minPrice) { conditions.push(`p.base_price >= $${idx++}`); params.push(Number(minPrice)); }
    if (maxPrice) { conditions.push(`p.base_price <= $${idx++}`); params.push(Number(maxPrice)); }

    const sortMap = {
      created_at_desc: 'p.created_at DESC',
      created_at_asc: 'p.created_at ASC',
      price_asc: 'p.base_price ASC',
      price_desc: 'p.base_price DESC',
    };
    const orderBy = sortMap[sort] || 'p.created_at DESC';
    const offset = (Math.max(1, Number(page)) - 1) * Math.min(50, Number(limit));
    params.push(Math.min(50, Number(limit)), offset);

    const { rows } = await db.query(`
      SELECT p.id, p.title, p.base_price, p.tags, p.created_at,
        c.name AS category_name, COALESCE(u.display_name, u.username) AS seller_name,
        (SELECT url FROM product_images WHERE product_id = p.id AND is_primary = TRUE LIMIT 1) AS primary_image,
        COUNT(*) OVER() AS total_count
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN users u ON u.id = p.seller_id
      WHERE ${conditions.join(' AND ')}
      ORDER BY ${orderBy}
      LIMIT $${idx++} OFFSET $${idx}
    `, params);

    const total = rows[0]?.total_count ?? 0;
    res.json({ data: rows.map(({ total_count, ...r }) => r), meta: { total: Number(total), page: Number(page), limit: Number(limit) } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// GET /api/v1/products/mine — produits du vendeur connecté (tous statuts, y compris brouillons)
router.get('/mine', authenticate, async (req, res) => {
  try {
    const sellerId = req.user.id;
    const { status, page = 1, limit = 20 } = req.query;
    const conditions = ['p.seller_id = $1', "p.status != 'deleted'"];
    const params = [sellerId];
    let idx = 2;

    if (status) { conditions.push(`p.status = $${idx++}`); params.push(status); }

    const limitNum = Math.min(50, Number(limit) || 20);
    const offset = (Math.max(1, Number(page) || 1) - 1) * limitNum;
    params.push(limitNum, offset);

    const { rows } = await db.query(`
      SELECT p.id, p.title, p.base_price, p.status, p.tags, p.created_at,
        c.name AS category_name,
        (SELECT url FROM product_images WHERE product_id = p.id AND is_primary = TRUE LIMIT 1) AS primary_image,
        COALESCE((SELECT SUM(stock_quantity) FROM product_variants WHERE product_id = p.id), 0) AS total_stock,
        COUNT(*) OVER() AS total_count
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      WHERE ${conditions.join(' AND ')}
      ORDER BY p.created_at DESC
      LIMIT $${idx++} OFFSET $${idx}
    `, params);

    const total = rows[0]?.total_count ?? 0;
    res.json({
      data: rows.map(({ total_count, ...r }) => r),
      meta: { total: Number(total), page: Number(page), limit: limitNum },
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// GET /api/v1/products/:id
router.get('/:id', async (req, res) => {
  try {
    const { rows: [product] } = await db.query(`
      SELECT p.*, c.name AS category_name, COALESCE(u.display_name, u.username) AS seller_name
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN users u ON u.id = p.seller_id
      WHERE p.id = $1 AND p.status != 'deleted'
    `, [req.params.id]);

    if (!product) return res.status(404).json({ error: 'Produit introuvable' });

    const [{ rows: variants }, { rows: images }] = await Promise.all([
      db.query('SELECT * FROM product_variants WHERE product_id = $1 ORDER BY updated_at', [req.params.id]),
      db.query('SELECT * FROM product_images WHERE product_id = $1 ORDER BY position, created_at', [req.params.id]),
    ]);

    res.json({ ...product, variants, images });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// POST /api/v1/products
router.post('/', authenticate, async (req, res) => {
  try {
    const { name, title, description, base_price, category_id, tags = [], variants = [] } = req.body;
    const productTitle = title || name;
    if (!productTitle || base_price == null) return res.status(400).json({ error: 'title et base_price sont requis' });

    // Générer un slug unique à partir du titre
    const baseSlug = productTitle
      .toLowerCase()
      .normalize('NFD').replace(/[\u0300-\u036f]/g, '')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/(^-|-$)/g, '');
    const slug = `${baseSlug || 'produit'}-${Date.now().toString(36)}`;

    const { rows: [product] } = await db.query(`
      INSERT INTO products (seller_id, category_id, title, slug, description, base_price, tags)
      VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *
    `, [req.user.id, category_id || null, productTitle, slug, description, base_price, tags]);

    res.status(201).json(product);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// PUT /api/v1/products/:id
router.put('/:id', authenticate, async (req, res) => {
  try {
    const check = await assertOwner(req.params.id, req.user.id);
    if (check.error) return res.status(check.status).json({ error: check.error });

    const allowed = ['title', 'description', 'base_price', 'category_id', 'tags', 'status'];
    const updates = [];
    const params = [];
    let idx = 1;

    for (const key of allowed) {
      if (req.body[key] !== undefined) { updates.push(`${key} = $${idx++}`); params.push(req.body[key]); }
    }
    if (!updates.length) return res.status(400).json({ error: 'Aucun champ à mettre à jour' });

    params.push(req.params.id);
    const { rows: [product] } = await db.query(
      `UPDATE products SET ${updates.join(', ')} WHERE id = $${idx} RETURNING *`, params
    );
    res.json(product);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// DELETE /api/v1/products/:id
router.delete('/:id', authenticate, async (req, res) => {
  try {
    const check = await assertOwner(req.params.id, req.user.id);
    if (check.error) return res.status(check.status).json({ error: check.error });
    await db.query("UPDATE products SET status = 'deleted' WHERE id = $1", [req.params.id]);
    res.json({ message: 'Produit supprimé' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// POST /api/v1/products/:id/images
router.post('/:id/images', authenticate, upload.array('images', 5), async (req, res) => {
  try {
    const check = await assertOwner(req.params.id, req.user.id);
    if (check.error) return res.status(check.status).json({ error: check.error });
    if (!req.files?.length) return res.status(400).json({ error: 'Aucune image fournie' });

    const { rows: [existing] } = await db.query(
      'SELECT id FROM product_images WHERE product_id = $1 AND is_primary = TRUE', [req.params.id]
    );

    const uploaded = await Promise.all(
      req.files.map((f, i) =>
        uploadToCloudinary(f.buffer, `zova/products/${req.params.id}`)
          .then(result => ({
            product_id: req.params.id,
            url: result.secure_url,
            cloudinary_id: result.public_id,
            is_primary: !existing && i === 0,
            position: i,
          }))
      )
    );

    const insertValues = uploaded.map((_, i) =>
      `($${i * 5 + 1}, $${i * 5 + 2}, $${i * 5 + 3}, $${i * 5 + 4}, $${i * 5 + 5})`
    ).join(',');

    const insertParams = uploaded.flatMap(img =>
      [img.product_id, img.url, img.cloudinary_id, img.is_primary, img.position]
    );

    const { rows } = await db.query(
      `INSERT INTO product_images (product_id, url, cloudinary_id, is_primary, position) VALUES ${insertValues} RETURNING *`,
      insertParams
    );
    res.status(201).json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur upload image' });
  }
});

// POST /api/v1/products/:id/variants
router.post('/:id/variants', authenticate, async (req, res) => {
  try {
    const check = await assertOwner(req.params.id, req.user.id);
    if (check.error) return res.status(check.status).json({ error: check.error });

    const { sku, size, color, title, price, stock = 0 } = req.body;
    const variantTitle = title || [size, color].filter(Boolean).join(' / ') || 'Variante';
    const attributes = { ...(size ? { size } : {}), ...(color ? { color } : {}) };
    const { rows: [variant] } = await db.query(`
      INSERT INTO product_variants (product_id, sku, title, attributes, price_override, stock_quantity)
      VALUES ($1, $2, $3, $4, $5, $6) RETURNING *
    `, [req.params.id, sku || null, variantTitle, JSON.stringify(attributes), price ?? null, stock]);

    res.status(201).json(variant);
  } catch (err) {
    if (err.code === '23505') return res.status(409).json({ error: 'SKU déjà utilisé' });
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

export default router;