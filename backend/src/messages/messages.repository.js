import { db } from '../config/database.js';

export async function findConversationsForUser(userId) {
  const { rows } = await db.query(`
    SELECT
      c.id, c.last_message, c.last_message_at, c.updated_at,
      CASE WHEN c.participant1 = $1 THEN c.unread_count1 ELSE c.unread_count2 END as unread_count,
      CASE WHEN c.participant1 = $1 THEN u2.id ELSE u1.id END as other_user_id,
      CASE WHEN c.participant1 = $1 THEN u2.username ELSE u1.username END as other_username,
      CASE WHEN c.participant1 = $1 THEN u2.is_verified ELSE u1.is_verified END as other_verified
    FROM conversations c
    JOIN users u1 ON u1.id = c.participant1
    JOIN users u2 ON u2.id = c.participant2
    WHERE c.participant1 = $1 OR c.participant2 = $1
    ORDER BY c.last_message_at DESC NULLS LAST
  `, [userId]);
  return rows;
}

export async function findConversationForParticipant(conversationId, userId) {
  const { rows } = await db.query(
    `SELECT id FROM conversations WHERE id = $1 AND (participant1 = $2 OR participant2 = $2)`,
    [conversationId, userId]
  );
  return rows[0] || null;
}

export async function findMessages(conversationId, limit, offset) {
  const { rows } = await db.query(`
    SELECT m.id, m.content, m.is_read, m.created_at, m.sender_id,
           m.voice_note_url, m.voice_duration_ms, m.voice_waveform,
           u.username as sender_username, u.is_verified as sender_verified
    FROM messages m
    JOIN users u ON u.id = m.sender_id
    WHERE m.conversation_id = $1
    ORDER BY m.created_at ASC
    LIMIT $2 OFFSET $3
  `, [conversationId, limit, offset]);
  return rows;
}

export async function markMessagesAsRead(conversationId, readerId) {
  await db.query(`
    UPDATE messages SET is_read = TRUE, read_at = NOW()
    WHERE conversation_id = $1 AND sender_id != $2 AND is_read = FALSE
  `, [conversationId, readerId]);
}

export async function resetUnreadCount(conversationId, readerId) {
  await db.query(`
    UPDATE conversations SET
      unread_count1 = CASE WHEN participant1 = $2 THEN 0 ELSE unread_count1 END,
      unread_count2 = CASE WHEN participant2 = $2 THEN 0 ELSE unread_count2 END
    WHERE id = $1
  `, [conversationId, readerId]);
}

export async function findActiveUser(userId) {
  const { rows } = await db.query(`SELECT id, username FROM users WHERE id = $1 AND status = 'active'`, [userId]);
  return rows[0] || null;
}

export async function findConversationBetween(p1, p2) {
  const { rows } = await db.query(
    `SELECT id FROM conversations WHERE participant1 = $1 AND participant2 = $2`,
    [p1, p2]
  );
  return rows[0] || null;
}

export async function createConversation(p1, p2) {
  const { rows } = await db.query(
    `INSERT INTO conversations (participant1, participant2) VALUES ($1, $2) RETURNING id`,
    [p1, p2]
  );
  return rows[0];
}

export async function insertMessage(conversationId, senderId, content) {
  const { rows } = await db.query(`
    INSERT INTO messages (conversation_id, sender_id, content)
    VALUES ($1, $2, $3)
    RETURNING id, content, sender_id, is_read, created_at, voice_note_url, voice_duration_ms, voice_waveform
  `, [conversationId, senderId, content]);
  return rows[0];
}

export async function insertVoiceMessage(conversationId, senderId, { voiceNoteUrl, durationMs, waveform }) {
  const { rows } = await db.query(`
    INSERT INTO messages (conversation_id, sender_id, content, voice_note_url, voice_duration_ms, voice_waveform)
    VALUES ($1, $2, '🎤 Message vocal', $3, $4, $5)
    RETURNING id, content, sender_id, is_read, created_at, voice_note_url, voice_duration_ms, voice_waveform
  `, [conversationId, senderId, voiceNoteUrl, durationMs || 0, JSON.stringify(waveform || [])]);
  return rows[0];
}

export async function touchConversationOnSend(conversationId, content, senderId) {
  await db.query(`
    UPDATE conversations SET
      last_message    = $1,
      last_message_at = NOW(),
      updated_at      = NOW(),
      unread_count1   = CASE WHEN participant1 != $3 THEN unread_count1 + 1 ELSE unread_count1 END,
      unread_count2   = CASE WHEN participant2 != $3 THEN unread_count2 + 1 ELSE unread_count2 END
    WHERE id = $2
  `, [content, conversationId, senderId]);
}

export async function deleteMessage(id, senderId) {
  await db.query(`DELETE FROM messages WHERE id = $1 AND sender_id = $2`, [id, senderId]);
}
