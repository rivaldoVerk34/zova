import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate } from '../middleware/authenticate.js';
import * as assistantController from './assistant.controller.js';

const router = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

router.post('/message', authenticate,
  [body('message').notEmpty().isLength({ max: 1000 }).withMessage('Message requis (max 1000 caractères)')],
  validate,
  assistantController.sendMessage
);

router.post('/message/stream', authenticate,
  [body('message').notEmpty().isLength({ max: 1000 }).withMessage('Message requis (max 1000 caractères)')],
  validate,
  assistantController.streamMessage
);

router.get('/conversation-id', authenticate, assistantController.getConversationId);

router.post('/smart-replies', authenticate,
  [body('lastMessage').notEmpty().isLength({ max: 1000 }).withMessage('lastMessage requis')],
  validate,
  assistantController.getSmartReplies
);

export default router;
