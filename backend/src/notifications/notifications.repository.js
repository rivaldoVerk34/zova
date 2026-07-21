import { db } from '../config/database.js';

export async function findByRecipient(recipientId, limit, offset) {
  const { rows } = await db.query(`
    SELECT
      n.id, n.type, n.title, n.body, n.is_read,
      n.created_at, n.read_at,
      u.username as actor_username,
      u.avatar_url as actor_avatar,
      u.is_verified as actor_verified
    FROM notifications n
    LEFT JOIN users u ON u.id = n.actor_id
    WHERE n.recipient_id = $1
    ORDER BY n.created_at DESC
    LIMIT $2 OFFSET $3
  `, [recipientId, limit, offset]);
  return rows;
}

export async function countUnread(recipientId) {
  const { rows } = await db.query(
    `SELECT COUNT(*) FROM notifications WHERE recipient_id = $1 AND is_read = FALSE`,
    [recipientId]
  );
  return parseInt(rows[0].count);
}

export async function markAllAsRead(recipientId) {
  await db.query(
    `UPDATE notifications SET is_read = TRUE, read_at = NOW() WHERE recipient_id = $1 AND is_read = FALSE`,
    [recipientId]
  );
}

export async function markOneAsRead(id, recipientId) {
  await db.query(
    `UPDATE notifications SET is_read = TRUE, read_at = NOW() WHERE id = $1 AND recipient_id = $2`,
    [id, recipientId]
  );
}

export async function remove(id, recipientId) {
  await db.query(
    `DELETE FROM notifications WHERE id = $1 AND recipient_id = $2`,
    [id, recipientId]
  );
}
