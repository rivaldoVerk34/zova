import { Router } from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as ctrl from './groupDeals.controller.js';

const router = Router();
router.post('/', authenticate, ctrl.createDeal);
router.post('/:dealId/join', authenticate, ctrl.joinDeal);
router.get('/:dealId', authenticate, ctrl.getDeal);
router.get('/', authenticate, ctrl.listDeals);
export default router;
