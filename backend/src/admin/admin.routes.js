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

// ── Demandes de Vérification Badge Bleu (KYC) ───────────────
import * as verifService from '../users/verification.service.js';

router.get('/verification-requests', async (req, res, next) => {
  try {
    const list = await verifService.listVerificationRequests(req.query);
    res.json({ success: true, data: list });
  } catch (err) { next(err); }
});

router.post(
  '/verification-requests/:id/review',
  [
    param('id').isUUID(),
    body('decision').isIn(['approved', 'rejected']).withMessage("La décision doit être 'approved' ou 'rejected'"),
    body('rejectionReason').optional().isString().isLength({ max: 500 }),
  ],
  validate,
  async (req, res, next) => {
    try {
      const result = await verifService.reviewVerificationRequest(
        req.params.id,
        req.user.id,
        req.body.decision,
        req.body.rejectionReason
      );
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }
);

export default router;
