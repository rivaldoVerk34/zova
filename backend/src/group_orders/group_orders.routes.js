import express from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as groupOrdersController from './group_orders.controller.js';

const router = express.Router();

router.get('/', groupOrdersController.list);
router.get('/:id', groupOrdersController.getDetail);
router.post('/', authenticate, groupOrdersController.create);
router.post('/:id/join', authenticate, groupOrdersController.join);

export default router;
