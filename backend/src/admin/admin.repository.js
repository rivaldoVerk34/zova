import { db } from '../config/database.js';

const REVERSIBLE_TO = 'active';

export async function setUserStatus(userId, status, moderatorId, reason) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `UPDATE users SET status = $1, updated_at = NOW()
       WHERE id = $2 AND deleted_at IS NULL
       RETURNING id, username, status, role`,
      [status, userId]
    );
    if (!rows[0]) return null;

    await trx.query(
      `INSERT INTO audit_logs (user_id, action, entity_type, entity_id, new_values)
       VALUES ($1, $2, 'user', $1, $3)`,
      [userId, `moderation.status_changed_to_${status}`,
       JSON.stringify({ moderatorId, reason: reason || null, newStatus: status })]
    );

    return rows[0];
  });
  // UPDATE et INSERT dans la même transaction : si l'audit log échoue, le changement de statut
  // est annulé aussi (rollback) — jamais de ban "silencieux" en base sans trace d'audit
}

export async function banUser(userId, moderatorId, reason) {
  return setUserStatus(userId, 'banned', moderatorId, reason);
}

export async function suspendUser(userId, moderatorId, reason) {
  return setUserStatus(userId, 'suspended', moderatorId, reason);
}

export async function unbanUser(userId, moderatorId, reason) {
  return setUserStatus(userId, REVERSIBLE_TO, moderatorId, reason);
}

export async function findUserForModeration(userId) {
  const { rows } = await db.query(
    `SELECT id, username, email, role, status, created_at FROM users WHERE id = $1 AND deleted_at IS NULL`,
    [userId]
  );
  return rows[0] || null;
}
