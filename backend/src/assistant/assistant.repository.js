import { db } from '../config/database.js';

export const ASSISTANT_ID = '004b718f-3faa-4150-84a0-1290b7b43a16';

export async function findConversation(userId) {
  const { rows } = await db.query(`
    SELECT id FROM conversations
    WHERE (participant1 = $1 AND participant2 = $2) OR (participant1 = $2 AND participant2 = $1)
  `, [userId, ASSISTANT_ID]);
  return rows[0] || null;
}

export async function createConversation(userId) {
  const { rows } = await db.query(
    `INSERT INTO conversations (participant1, participant2) VALUES ($1, $2) RETURNING id`,
    [userId, ASSISTANT_ID]
  );
  return rows[0];
}

export async function insertMessage(conversationId, senderId, content) {
  const { rows } = await db.query(
    `INSERT INTO messages (conversation_id, sender_id, content) VALUES ($1, $2, $3) RETURNING *`,
    [conversationId, senderId, content]
  );
  return rows[0];
}

export async function touchConversation(conversationId, lastMessage) {
  await db.query(
    `UPDATE conversations SET last_message = $1, last_message_at = NOW(), updated_at = NOW() WHERE id = $2`,
    [lastMessage.slice(0, 100), conversationId]
  );
}
