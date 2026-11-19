import express from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import { rateLimiter } from '../middleware/rateLimiter.js';
import * as auctionController from './auction.controller.js';

const router = express.Router();

const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.get('/', auctionController.list);
router.get('/:id', auctionController.getDetail);

router.post('/:id/bid', authenticate, rateLimiter.bid,
  [
    body('amount')
      .isFloat({ gt: 0 })
      .withMessage('Montant invalide : doit être un nombre positif'),
  ],
  validate,
  auctionController.placeBid
);

router.post('/', authenticate, auctionController.create);

export default router;
