import { db } from '../config/database.js';
export async function logAudit({ action, entityType, entityId, userId, ipAddress }) {
  try {
    await db.query(
      `INSERT INTO audit_logs (user_id, action, entity_type, entity_id, ip_address)
       VALUES ($1, $2, $3, $4, $5)`,
      [userId || null, action, entityType || null, entityId || null, ipAddress || null]
    );
  } catch (err) {
    console.error('Audit log error:', err.message);
  }
}
