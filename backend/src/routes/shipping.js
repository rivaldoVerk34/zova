import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import { markShipped, markDelivered } from '../commerce/escrowRelease.js';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const router = express.Router();

const handle = (action) => async (req, res, next) => {
  try {
    if (!UUID.test(req.params.id)) return res.status(400).json({ error: 'Commande invalide' });
    const { found } = await action(req);
    if (!found) return res.status(409).json({ error: 'Commande introuvable ou statut incompatible' });
    res.json({ success: true });
  } catch (err) { next(err); }
};

router.post('/:id/ship', authenticate, handle((req) => markShipped(req.params.id, req.user.id)));

router.post('/:id/deliver', authenticate, (req, res, next) =>
  ['admin', 'superadmin'].includes(req.user.role) ? next() : res.status(403).json({ error: 'Réservé aux administrateurs' }),
  handle((req) => markDelivered(req.params.id)));

export default router;
