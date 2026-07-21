import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as trustController from './trust.controller.js';

const router = express.Router();

router.get('/:sellerId', trustController.getTrustScore);
router.post('/:sellerId/review', authenticate, trustController.submitReview);

export default router;
