import * as assistantService from './assistant.service.js';
import { ok } from '../core/http/respond.js';

export async function sendMessage(req, res, next) {
  try {
    const data = await assistantService.sendMessage(
      { id: req.user.id, username: req.user.username },
      req.body.message
    );
    ok(res, data);
  } catch (err) { next(err); }
}

export async function getConversationId(req, res, next) {
  try {
    ok(res, await assistantService.getConversationId(req.user.id));
  } catch (err) { next(err); }
}
