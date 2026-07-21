import { Router } from 'express';
import { authenticate } from '../middleware/authenticate.js';
import * as messagesController from './messages.controller.js';

const router = Router();

router.get('/', authenticate, messagesController.listConversations);
router.get('/:conversationId', authenticate, messagesController.listMessages);
router.post('/', authenticate, messagesController.sendMessage);
router.delete('/:id', authenticate, messagesController.deleteMessage);

export default router;
