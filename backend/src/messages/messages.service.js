import * as messagesRepo from './messages.repository.js';
import { toConversationDTO, toMessageDTO } from './messages.mapper.js';
import { ForbiddenError, NotFoundError, ValidationError } from '../core/errors/AppError.js';

export async function listMyConversations(userId) {
  const rows = await messagesRepo.findConversationsForUser(userId);
  return rows.map(toConversationDTO);
}

export async function listMessages(conversationId, userId, page, limit) {
  const conv = await messagesRepo.findConversationForParticipant(conversationId, userId);
  if (!conv) throw new ForbiddenError('Accès refusé');

  const offset = (page - 1) * limit;
  const rows = await messagesRepo.findMessages(conversationId, limit, offset);

  await messagesRepo.markMessagesAsRead(conversationId, userId);
  await messagesRepo.resetUnreadCount(conversationId, userId);

  return { data: rows.map(toMessageDTO), page, limit };
}

export async function sendMessage(sender, recipientId, content) {
  if (!recipientId || !content?.trim()) {
    throw new ValidationError('Destinataire et message requis');
  }

  const recipient = await messagesRepo.findActiveUser(recipientId);
  if (!recipient) throw new NotFoundError('Utilisateur introuvable');

  const p1 = sender.id < recipientId ? sender.id : recipientId;
  const p2 = sender.id < recipientId ? recipientId : sender.id;

  let conv = await messagesRepo.findConversationBetween(p1, p2);
  if (!conv) conv = await messagesRepo.createConversation(p1, p2);

  const trimmed = content.trim();
  const message = await messagesRepo.insertMessage(conv.id, sender.id, trimmed);
  await messagesRepo.touchConversationOnSend(conv.id, trimmed, sender.id);

  return {
    message: toMessageDTO({ ...message, sender_username: sender.username, sender_verified: undefined }),
    conversationId: conv.id,
    recipientId,
  };
}

export async function sendVoiceMessage(sender, recipientId, { voiceNoteUrl, durationMs, waveform }) {
  if (!recipientId || !voiceNoteUrl) {
    throw new ValidationError('Destinataire et fichier audio requis');
  }

  const recipient = await messagesRepo.findActiveUser(recipientId);
  if (!recipient) throw new NotFoundError('Utilisateur introuvable');

  const p1 = sender.id < recipientId ? sender.id : recipientId;
  const p2 = sender.id < recipientId ? recipientId : sender.id;

  let conv = await messagesRepo.findConversationBetween(p1, p2);
  if (!conv) conv = await messagesRepo.createConversation(p1, p2);

  const message = await messagesRepo.insertVoiceMessage(conv.id, sender.id, {
    voiceNoteUrl,
    durationMs,
    waveform,
  });
  await messagesRepo.touchConversationOnSend(conv.id, '🎤 Message vocal', sender.id);

  return {
    message: toMessageDTO({ ...message, sender_username: sender.username, sender_verified: undefined }),
    conversationId: conv.id,
    recipientId,
  };
}

export async function deleteMessage(id, senderId) {
  await messagesRepo.deleteMessage(id, senderId);
}
