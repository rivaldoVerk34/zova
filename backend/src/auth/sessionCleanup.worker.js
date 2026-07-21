import { db } from '../config/database.js';

const CLEANUP_INTERVAL = 60 * 60 * 1000; // toutes les heures
const INACTIVE_RETENTION_DAYS = 30;

async function cleanupSessions() {
  const expired = await db.query(`DELETE FROM auth_sessions WHERE expires_at < NOW() RETURNING id`);
  const inactive = await db.query(
    `DELETE FROM auth_sessions WHERE is_active = FALSE AND last_used_at < NOW() - INTERVAL '${INACTIVE_RETENTION_DAYS} days' RETURNING id`
  );
  console.log(`🧹 Sessions nettoyées : ${expired.rows.length} expirées, ${inactive.rows.length} inactives (> ${INACTIVE_RETENTION_DAYS}j)`);
}

export function startSessionCleanupWorker() {
  cleanupSessions().catch(err => console.error('❌ Nettoyage sessions initial:', err));
  setInterval(() => {
    cleanupSessions().catch(err => console.error('❌ Nettoyage sessions:', err));
  }, CLEANUP_INTERVAL);
}
