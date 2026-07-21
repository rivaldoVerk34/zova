import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as auctionController from './auction.controller.js';

const router = express.Router();

router.get('/', auctionController.list);
router.get('/:id', auctionController.getDetail);
router.post('/:id/bid', authenticate, auctionController.placeBid);
router.post('/', authenticate, auctionController.create);

export default router;
