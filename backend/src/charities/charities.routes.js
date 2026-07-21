import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as charitiesController from './charities.controller.js';

const router = express.Router();

router.get('/', charitiesController.list);
router.get('/:id', charitiesController.getDetail);
router.post('/:id/donate', authenticate, charitiesController.donate);

export default router;
