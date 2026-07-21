import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import * as reviewsController from './reviews.controller.js';

const router = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.get('/product/:productId', reviewsController.listByProduct);

router.post('/product/:productId', authenticate,
  [
    body('rating').isInt({ min: 1, max: 5 }).withMessage('Note entre 1 et 5 requise'),
    body('body').optional().isLength({ max: 2000 }).withMessage('Avis trop long (max 2000 caractères)'),
  ],
  validate,
  reviewsController.createReview
);

router.post('/:id/reply', authenticate,
  [body('reply').notEmpty().isLength({ max: 1000 }).withMessage('Réponse requise (max 1000 caractères)')],
  validate,
  reviewsController.replyToReview
);

router.post('/:id/helpful', authenticate, reviewsController.voteHelpful);

export default router;
