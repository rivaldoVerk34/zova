import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import { upload as uploadMiddleware } from './cloudinary.gateway.js';
import * as videosController from './videos.controller.js';

const router = Router();

const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.post('/upload', authenticate, uploadMiddleware.single('video'), videosController.upload);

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
router.get('/trending', videosController.listTrending);
router.get('/explore', videosController.listExplore);
router.get('/hashtags/trending', videosController.listTrendingHashtags);
router.get('/user/:username', videosController.listByUsername);

router.get('/:id', videosController.getDetail);
router.post('/:id/view', authenticate, videosController.recordView);
router.delete('/:id', authenticate, videosController.remove);

router.get('/:id/comments', videosController.listComments);
router.post('/:id/comments', authenticate,
  [body('content').trim().notEmpty().isLength({ max: 500 })],
  validate,
  videosController.createComment
);

export default router;
