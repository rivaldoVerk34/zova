import { Router } from 'express';
import { body, param, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import { requireRole } from '../middleware/requireRole.js';
import * as adminController from './admin.controller.js';
import * as commerceController from '../commerce/commerce.controller.js';

const router = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

// Toutes les routes admin exigent moderator/admin/superadmin
router.use(authenticate, requireRole('moderator', 'admin', 'superadmin'));

// ── Statistiques et Analytics ──────────────────────────────
router.get('/overview', adminController.getDashboardOverview);
router.get('/revenues', adminController.getRevenueStats);

router.post('/users/:userId/ban',
  [param('userId').isUUID(), body('reason').optional().isString().isLength({ max: 500 })],
  validate,
  adminController.banUser
);

router.post('/users/:userId/suspend',
  [param('userId').isUUID(), body('reason').optional().isString().isLength({ max: 500 })],
  validate,
  adminController.suspendUser
);

router.post('/users/:userId/unban',
  [param('userId').isUUID(), body('reason').optional().isString().isLength({ max: 500 })],
  validate,
  adminController.unbanUser
);

// ── Litiges escrow ──────────────────────────────────────────
router.get('/disputes', commerceController.listDisputes);
router.post('/disputes/:holdId/resolve',
  [param('holdId').isUUID(), body('decision').isIn(['refund', 'release']).withMessage("decision doit être 'refund' ou 'release'")],
  validate,
  commerceController.resolveDispute
);

export default router;
