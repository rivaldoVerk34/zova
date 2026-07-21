import { db } from '../config/database.js';

export async function getAggregateMetrics() {
  const { rows } = await db.query(`
    SELECT
      (SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE paid_at IS NOT NULL AND cancelled_at IS NULL) AS total_gmv,
      (SELECT COUNT(*) FROM orders WHERE paid_at IS NOT NULL AND cancelled_at IS NULL) AS total_orders,
      (SELECT COUNT(*) FROM users WHERE deleted_at IS NULL) AS total_users,
      (SELECT COUNT(*) FROM users WHERE is_creator = TRUE AND deleted_at IS NULL) AS active_creators,
      (SELECT COUNT(DISTINCT country_code) FROM users WHERE deleted_at IS NULL) AS countries_reached,
      (SELECT COALESCE(SUM(amount), 0) FROM donations WHERE status = 'completed') AS total_donations
  `);
  return rows[0];
}

export async function getTopCreators(limit = 5) {
  const { rows } = await db.query(`
    SELECT u.username, COUNT(o.id) AS orders, COALESCE(SUM(o.total_amount), 0) AS revenue
    FROM orders o
    JOIN users u ON u.id = o.seller_id
    WHERE o.paid_at IS NOT NULL AND o.cancelled_at IS NULL
    GROUP BY u.id, u.username
    ORDER BY revenue DESC
    LIMIT $1
  `, [limit]);
  return rows;
}

export async function getTopCharities(limit = 5) {
  const { rows } = await db.query(`
    SELECT name, total_raised, donor_count
    FROM charities
    WHERE is_active = TRUE
    ORDER BY total_raised DESC
    LIMIT $1
  `, [limit]);
  return rows;
}
