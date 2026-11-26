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

// ── LIVE BATTLES PK (Duels de créateurs avec score & cadeaux) ─
import * as battleService from './liveBattle.service.js';

router.post(
  '/:id/battle/start',
  authenticate,
  [
    body('challengerStreamId').isUUID().withMessage('challengerStreamId UUID requis'),
    body('durationSeconds').optional().isInt({ min: 60, max: 1800 }),
  ],
  validate,
  async (req, res, next) => {
    try {
      const battle = await battleService.startBattle(
        req.user.id,
        req.params.id,
        req.body.challengerStreamId,
        req.body.durationSeconds || 300
      );
      res.status(201).json({ success: true, data: battle });
    } catch (err) { next(err); }
  }
);

router.get('/:id/battle', async (req, res, next) => {
  try {
    const battle = await battleService.getActiveBattle(req.params.id);
    res.json({ success: true, data: battle });
  } catch (err) { next(err); }
});

// ── SUPER-CHAT LIVE (30% plateforme / 70% créateur) ─────────────────────────
import { sendSuperChat, getRecentSuperChats } from './superChat.service.js';
import { requireIdempotency } from '../middleware/idempotency.js';

router.post(
  '/:id/super-chat',
  authenticate,
  requireIdempotency,
  [
    body('message').trim().notEmpty().isLength({ max: 150 }).withMessage('Message requis (max 150 chars)'),
    body('coinAmount').isInt({ min: 10 }).withMessage('Minimum 10 ZOVA Coins'),
  ],
  validate,
  async (req, res, next) => {
    try {
      const result = await sendSuperChat(req.user.id, req.params.id, {
        message: req.body.message,
        coinAmount: Number(req.body.coinAmount),
      });
      res.status(201).json({ success: true, ...result });
    } catch (err) { next(err); }
  }
);

router.get('/:id/super-chat', async (req, res, next) => {
  try {
    const items = await getRecentSuperChats(req.params.id);
    res.json({ success: true, data: items });
  } catch (err) { next(err); }
});

export default router;
