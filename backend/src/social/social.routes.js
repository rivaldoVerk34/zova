import { Router }                 from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate }           from '../middleware/authenticate.js';
import * as socialController      from './social.controller.js';

const router   = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

// ── FOLLOWS ──────────────────────────────────────────────────
router.post('/follow/:userId', authenticate, socialController.follow);
router.delete('/follow/:userId', authenticate, socialController.unfollow);
router.get('/followers/:userId', socialController.listFollowers);
router.get('/following/:userId', socialController.listFollowing);
router.get('/is-following/:userId', authenticate, socialController.isFollowing);

// ── LIKES ─────────────────────────────────────────────────────
router.post('/like/:videoId', authenticate, socialController.like);
router.delete('/like/:videoId', authenticate, socialController.unlike);

// ── COMMENTAIRES ──────────────────────────────────────────────
router.get('/comments/:videoId', socialController.listComments);
router.post('/comments/:videoId', authenticate,
  [body('content').trim().notEmpty().isLength({ max: 500 }).withMessage('Commentaire max 500 caractères')],
  validate,
  socialController.createComment
);
router.delete('/comments/:commentId', authenticate, socialController.deleteComment);

// ── NOTIFICATIONS (déléguées au module notifications) ─────────
router.get('/notifications', authenticate, socialController.listNotifications);
router.patch('/notifications/read', authenticate, socialController.markAllNotificationsRead);

// ── BLOCK ─────────────────────────────────────────────────────
router.post('/block/:userId', authenticate, socialController.block);
router.delete('/block/:userId', authenticate, socialController.unblock);
router.get('/blocks', authenticate, socialController.listBlocks);

export default router;
