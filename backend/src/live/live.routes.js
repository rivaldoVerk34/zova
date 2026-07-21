import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import * as liveController from './live.controller.js';

const router = Router();

const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.get('/ping', liveController.ping);
router.get('/token', authenticate, liveController.getAgoraToken);
router.get('/gifts/list', liveController.listGifts);
router.post('/gifts', authenticate,
  [
    body('name').trim().notEmpty().withMessage('Nom requis'),
    body('coinCost').isInt({ min: 1 }).withMessage('Coût en coins invalide'),
    body('animationType').optional().isIn(['basic', 'epic', 'legendary']).withMessage('Type animation invalide'),
  ],
  validate,
  liveController.createGift
);
router.patch('/gifts/:giftId', authenticate, liveController.updateGift);

router.get('/', liveController.list);

router.post('/start', authenticate,
  [
    body('title').trim().notEmpty().isLength({ max: 200 }).withMessage('Titre requis (max 200 chars)'),
    body('category').notEmpty().withMessage('Catégorie requise'),
    body('productId').optional().isUUID().withMessage('productId invalide'),
  ],
  validate,
  liveController.start
);

router.get('/:id', liveController.getDetail);
router.post('/:id/end', authenticate, liveController.end);

router.post('/:id/chat', authenticate,
  [body('message').trim().notEmpty().isLength({ max: 300 }).withMessage('Message vide ou trop long')],
  validate,
  liveController.sendChat
);

router.get('/:id/chat', liveController.getChatHistory);

router.post('/:id/gift', authenticate,
  [
    body('giftId').isUUID().withMessage('giftId invalide'),
    body('quantity').isInt({ min: 1, max: 100 }).withMessage('Quantité invalide'),
  ],
  validate,
  liveController.sendGift
);

router.get('/:id/viewers', liveController.getViewers);
router.post('/:id/join', authenticate, liveController.join);
router.post('/:id/leave', authenticate, liveController.leave);

export default router;
