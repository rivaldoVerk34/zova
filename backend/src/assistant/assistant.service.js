import * as assistantRepo from './assistant.repository.js';
import { tryRuleBasedReply } from './assistant.rules.js';
import { askGemini, askGeminiSmartReplies, streamGemini } from './assistant.gemini.js';

async function getOrCreateConversationId(userId) {
  const existing = await assistantRepo.findConversation(userId);
  if (existing) return existing.id;
  const created = await assistantRepo.createConversation(userId);
  return created.id;
}

export async function sendMessage(user, message) {
  const conversationId = await getOrCreateConversationId(user.id);

  // Historique AVANT d'insérer le message courant, pour ne pas se répéter dans le prompt
  const history = await assistantRepo.findRecentMessages(conversationId, 20);

  await assistantRepo.insertMessage(conversationId, user.id, message);

  let reply = await tryRuleBasedReply(user.id, message);
  let source = 'rules';

  if (!reply) {
    reply = await askGemini(message, user.username, history, assistantRepo.ASSISTANT_ID);
    source = 'gemini';
  }

  const savedReply = await assistantRepo.insertMessage(conversationId, assistantRepo.ASSISTANT_ID, reply);
  await assistantRepo.touchConversation(conversationId, reply);

  return { reply: savedReply, conversationId, source };
}

export async function sendMessageStream(user, message, onDelta) {
  const conversationId = await getOrCreateConversationId(user.id);
  const history = await assistantRepo.findRecentMessages(conversationId, 20);

  await assistantRepo.insertMessage(conversationId, user.id, message);

  const ruleReply = await tryRuleBasedReply(user.id, message);
  let reply;
  let source;

  if (ruleReply) {
    // Réponse par règle déjà calculée d'un coup : on l'envoie en un seul morceau,
    // pas besoin de simuler un effet de streaming sur du texte non généré par l'IA.
    onDelta(ruleReply);
    reply = ruleReply;
    source = 'rules';
  } else {
    reply = await streamGemini(message, user.username, history, assistantRepo.ASSISTANT_ID, onDelta);
    source = 'gemini';
  }

  const savedReply = await assistantRepo.insertMessage(conversationId, assistantRepo.ASSISTANT_ID, reply);
  await assistantRepo.touchConversation(conversationId, reply);

  return { messageId: savedReply.id, conversationId, source };
}

export async function getConversationId(userId) {
  const conversationId = await getOrCreateConversationId(userId);
  return { conversationId, assistantId: assistantRepo.ASSISTANT_ID };
}

export async function getSmartReplies(user, lastMessage) {
  const suggestions = await askGeminiSmartReplies(lastMessage, user.username);
  return { suggestions };
}
