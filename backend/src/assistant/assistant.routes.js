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

router.get('/conversation-id', authenticate, assistantController.getConversationId);

export default router;
