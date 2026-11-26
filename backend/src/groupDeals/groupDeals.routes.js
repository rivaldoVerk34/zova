import { Router } from 'express';
import { authenticate } from '../middleware/authenticate.js';
import { requireIdempotency } from '../middleware/idempotency.js';
import * as ctrl from './groupDeals.controller.js';

const router = Router();
router.post('/', authenticate, requireIdempotency, ctrl.createDeal);
router.post('/:dealId/join', authenticate, requireIdempotency, ctrl.joinDeal);
router.get('/:dealId', authenticate, ctrl.getDeal);
router.get('/', authenticate, ctrl.listDeals);
export default router;
