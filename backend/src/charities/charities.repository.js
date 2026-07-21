import { db } from '../config/database.js';

export async function findActive(category) {
  const { rows } = await db.query(`
    SELECT * FROM charities
    WHERE is_active = TRUE ${category ? 'AND category = $1' : ''}
    ORDER BY is_verified DESC, total_raised DESC
  `, category ? [category] : []);
  return rows;
}

export async function findById(id) {
  const { rows } = await db.query(
    'SELECT * FROM charities WHERE id = $1 AND is_active = TRUE',
    [id]
  );
  return rows[0] || null;
}

export async function findUpdates(charityId) {
  const { rows } = await db.query(
    'SELECT * FROM charity_updates WHERE charity_id = $1 ORDER BY created_at DESC LIMIT 5',
    [charityId]
  );
  return rows;
}

export async function findTopDonors(charityId) {
  const { rows } = await db.query(`
    SELECT u.username, d.amount, d.is_anonymous, d.created_at
    FROM donations d LEFT JOIN users u ON u.id = d.donor_id
    WHERE d.charity_id = $1 AND d.status = 'completed'
    ORDER BY d.amount DESC LIMIT 10
  `, [charityId]);
  return rows;
}

export async function insertDonation(charityId, donorId, data, ref) {
  const { amount, paymentMethod, message, isAnonymous } = data;
  await db.query(`
    INSERT INTO donations (charity_id, donor_id, amount, currency, payment_method, message, is_anonymous, status, transaction_ref)
    VALUES ($1,$2,$3,'XOF',$4,$5,$6,'completed',$7)
  `, [charityId, donorId, amount, paymentMethod, message, isAnonymous, ref]);
}

export async function incrementTotals(charityId, amount) {
  await db.query(
    'UPDATE charities SET total_raised = total_raised + $1, donor_count = donor_count + 1 WHERE id = $2',
    [amount, charityId]
  );
}
