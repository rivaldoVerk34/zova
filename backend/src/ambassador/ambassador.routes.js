import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as ambassadorController from './ambassador.controller.js';

const router = express.Router();

router.get('/me', authenticate, ambassadorController.getMyProfile);
router.post('/use-code', authenticate, ambassadorController.useReferralCode);
router.get('/leaderboard', ambassadorController.getLeaderboard);

export default router;
