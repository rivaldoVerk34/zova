import { Router } from 'express';
import multer from 'multer';
import { authenticate } from '../middleware/authenticate.js';
import * as messagesController from './messages.controller.js';

const voiceUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
});

const router = Router();

router.get('/', authenticate, messagesController.listConversations);
router.get('/:conversationId', authenticate, messagesController.listMessages);
router.post('/', authenticate, messagesController.sendMessage);
router.post('/voice', authenticate, voiceUpload.single('audio'), messagesController.sendVoiceMessage);
router.delete('/:id', authenticate, messagesController.deleteMessage);

export default router;
