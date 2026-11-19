import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import { rateLimiter } from '../middleware/rateLimiter.js';
import * as subController from './subscriptions.controller.js';

const router = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

// Routes publiques
router.get('/tiers', subController.getTiers);

// Routes authentifiées
router.get('/me', authenticate, subController.getMySubscription);
router.post(
  '/subscribe',
  authenticate,
  rateLimiter.payment,
  [body('tier').isIn(['monthly', 'annual']).withMessage("L'offre doit être 'monthly' ou 'annual'")],
  validate,
  subController.subscribe
);
router.post('/cancel', authenticate, subController.cancelRenew);

export default router;

