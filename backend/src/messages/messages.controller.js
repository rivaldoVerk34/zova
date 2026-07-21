import * as messagesService from './messages.service.js';
import { ok } from '../core/http/respond.js';

export async function listConversations(req, res, next) {
  try {
    ok(res, await messagesService.listMyConversations(req.user.id));
  } catch (err) { next(err); }
}

export async function listMessages(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 50);
    const result = await messagesService.listMessages(req.params.conversationId, req.user.id, page, limit);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function sendMessage(req, res, next) {
  try {
    const { recipientId, content } = req.body;
    const result = await messagesService.sendMessage(
      { id: req.user.id, username: req.user.username },
      recipientId,
      content
    );

    const io = req.app.get('io');
    if (io) {
      io.to(`conv:${result.conversationId}`).emit('new_message', {
        ...result.message,
        conversationId: result.conversationId,
      });
      io.to(`user:${result.recipientId}`).emit('new_conversation', { conversationId: result.conversationId });
    }

    res.status(201).json({
      success: true,
      data: { message: result.message, conversationId: result.conversationId },
    });
  } catch (err) { next(err); }
}

export async function deleteMessage(req, res, next) {
  try {
    await messagesService.deleteMessage(req.params.id, req.user.id);
    res.json({ success: true });
  } catch (err) { next(err); }
}
