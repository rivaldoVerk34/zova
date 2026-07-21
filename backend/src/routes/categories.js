// ============================================================
// ZOVA — src/routes/categories.js
// ============================================================

import express from 'express';
import { db } from '../config/database.js';

const router = express.Router();

// GET /api/v1/categories — liste plate des catégories actives
router.get('/', async (req, res) => {
  try {
    const { rows } = await db.query(`
      SELECT id, name, slug, parent_id
      FROM categories
      ORDER BY name ASC
    `);
    res.json({ data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

export default router;
