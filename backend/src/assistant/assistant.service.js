import * as assistantRepo from './assistant.repository.js';
import { tryRuleBasedReply } from './assistant.rules.js';
import { askGemini, askGeminiSmartReplies } from './assistant.gemini.js';

async function getOrCreateConversationId(userId) {
  const existing = await assistantRepo.findConversation(userId);
  if (existing) return existing.id;
  const created = await assistantRepo.createConversation(userId);
  return created.id;
}

export async function sendMessage(user, message) {
  const conversationId = await getOrCreateConversationId(user.id);

  await assistantRepo.insertMessage(conversationId, user.id, message);

  let reply = await tryRuleBasedReply(user.id, message);
  let source = 'rules';

  if (!reply) {
    reply = await askGemini(message, user.username);
    source = 'gemini';
  }

  const savedReply = await assistantRepo.insertMessage(conversationId, assistantRepo.ASSISTANT_ID, reply);
  await assistantRepo.touchConversation(conversationId, reply);

  return { reply: savedReply, conversationId, source };
}

export async function getConversationId(userId) {
  const conversationId = await getOrCreateConversationId(userId);
  return { conversationId, assistantId: assistantRepo.ASSISTANT_ID };
}

export async function getSmartReplies(user, lastMessage) {
  const suggestions = await askGeminiSmartReplies(lastMessage, user.username);
  return { suggestions };
}
