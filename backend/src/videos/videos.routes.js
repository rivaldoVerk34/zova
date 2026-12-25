import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate, optionalAuth } from '../middleware/authenticate.js';
import { rateLimiter } from '../middleware/rateLimiter.js';
import { upload as uploadMiddleware } from './cloudinary.gateway.js';
import * as videosController from './videos.controller.js';
import * as promoteController from './promote.controller.js';

const router = Router();

const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.post('/upload', authenticate, rateLimiter.upload, uploadMiddleware.single('video'), videosController.upload);

router.patch('/:id/publish', authenticate,
  [
    body('title').trim().notEmpty().isLength({ max: 300 }).withMessage('Titre requis (max 300 chars)'),
    body('visibility').isIn(['public', 'followers', 'private']).withMessage('Visibilité invalide'),
    body('durationMs').optional().isInt({ min: 0 }),
  ],
  validate,
  videosController.publish
);

router.get('/feed', authenticate, videosController.getFeed);
router.get('/trending', optionalAuth, videosController.listTrending);
router.get('/explore', optionalAuth, videosController.listExplore);
router.get('/hashtags/trending', videosController.listTrendingHashtags);
router.get('/user/:username', videosController.listByUsername);
router.get('/music/library', videosController.listMusicLibrary);

router.get('/:id', videosController.getDetail);
router.post('/:id/view', authenticate, videosController.recordView);
router.post('/:id/watch-reward', authenticate, videosController.rewardWatch);
router.delete('/:id', authenticate, videosController.remove);

router.get('/:id/comments', videosController.listComments);
router.post('/:id/comments', authenticate,
  [body('content').trim().notEmpty().isLength({ max: 500 })],
  validate,
  videosController.createComment
);

// ── ZOVA PROMOTE (Sponsorisation Vidéo & E-Commerce) ─────────
router.get('/promote/packages', promoteController.getPackages);
router.get('/promote/my-campaigns', authenticate, promoteController.getMyPromotions);
router.post(
  '/promote/launch',
  authenticate,
  rateLimiter.payment,
  [
    body('videoId').isUUID().withMessage('videoId UUID requis'),
    body('packageId').optional().isIn(['starter', 'booster', 'viral']),
    body('customBudget').optional().isFloat({ min: 1000 }),
  ],
  validate,
  promoteController.createPromotion
);
router.post('/promote/:promotionId/track-view', promoteController.trackView);

export default router;
