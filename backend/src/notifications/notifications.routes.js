import { Router } from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as notifController from './notifications.controller.js';

const router = Router();

router.get('/', authenticate, notifController.list);
router.patch('/read', authenticate, notifController.markAllAsRead);
router.patch('/:id/read', authenticate, notifController.markOneAsRead);
router.delete('/:id', authenticate, notifController.remove);

export default router;
