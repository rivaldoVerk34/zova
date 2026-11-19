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

export async function fetchRevenueStats({ period = '30d' } = {}) {
  const days = period === '7d' ? 7 : period === '90d' ? 90 : 30;

  // 1. Total et agrégation par type de revenu plateforme
  const revenueSummary = await db.query(`
    SELECT 
      COALESCE(source_type, 'total') AS source,
      SUM(amount) AS total_amount,
      COUNT(*) AS count
    FROM platform_revenues
    WHERE recorded_at >= NOW() - ($1 || ' days')::INTERVAL
    GROUP BY GROUPING SETS ((source_type), ())
  `, [days]);

  // 2. Volume transactionnel global
  const txnSummary = await db.query(`
    SELECT 
      type,
      status,
      COUNT(*) AS count,
      SUM(amount) AS total_amount
    FROM transactions
    WHERE created_at >= NOW() - ($1 || ' days')::INTERVAL
    GROUP BY type, status
  `, [days]);

  // 3. Dernières entrées de revenus
  const recentRevenues = await db.query(`
    SELECT id, source_type, source_id, amount, currency, recorded_at, metadata
    FROM platform_revenues
    ORDER BY recorded_at DESC
    LIMIT 20
  `);

  return {
    period: `${days}d`,
    revenueSummary: revenueSummary.rows,
    txnSummary: txnSummary.rows,
    recentRevenues: recentRevenues.rows,
  };
}

export async function fetchDashboardOverview() {
  const stats = await db.query(`
    SELECT
      (SELECT COUNT(*) FROM users WHERE deleted_at IS NULL) AS total_users,
      (SELECT COUNT(*) FROM users WHERE role = 'creator' AND deleted_at IS NULL) AS total_creators,
      (SELECT COUNT(*) FROM videos WHERE deleted_at IS NULL) AS total_videos,
      (SELECT COUNT(*) FROM orders WHERE status = 'paid' OR status = 'delivered') AS total_completed_orders,
      (SELECT COUNT(*) FROM escrow_holds WHERE status = 'held') AS active_escrows,
      (SELECT COUNT(*) FROM escrow_holds WHERE status = 'disputed') AS active_disputes,
      (SELECT COALESCE(SUM(amount), 0) FROM platform_revenues) AS all_time_platform_revenue
  `);

  return stats.rows[0];
}
