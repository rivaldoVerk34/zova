import { db } from '../config/database.js';

export async function findOpen() {
  const { rows } = await db.query(`
    SELECT go.*, p.title as product_title, p.images as product_images, p.base_price,
           u.username as organizer_username,
           (SELECT COUNT(*) FROM group_order_members WHERE group_order_id = go.id AND status = 'paid') as paid_members
    FROM group_orders go
    JOIN products p ON p.id = go.product_id
    JOIN users u ON u.id = go.organizer_id
    WHERE go.status = 'open' AND go.expires_at > NOW()
    ORDER BY go.created_at DESC
  `);
  return rows;
}

export async function findById(id) {
  const { rows } = await db.query(`
    SELECT go.*, p.title as product_title, p.images as product_images,
           u.username as organizer_username
    FROM group_orders go
    JOIN products p ON p.id = go.product_id
    JOIN users u ON u.id = go.organizer_id
    WHERE go.id = $1
  `, [id]);
  return rows[0] || null;
}

export async function findMembers(groupOrderId) {
  const { rows } = await db.query(`
    SELECT gom.*, u.username FROM group_order_members gom
    JOIN users u ON u.id = gom.user_id WHERE gom.group_order_id = $1
    ORDER BY gom.created_at ASC
  `, [groupOrderId]);
  return rows;
}

export async function findProduct(productId) {
  const { rows } = await db.query(
    'SELECT id, title, base_price FROM products WHERE id = $1',
    [productId]
  );
  return rows[0] || null;
}

export async function create(data) {
  const { productId, variantId, organizerId, title, totalAmount, targetMembers, amountPerMember, durationHours } = data;
  const { rows } = await db.query(`
    INSERT INTO group_orders (product_id, variant_id, organizer_id, title, total_amount, target_members, amount_per_member, expires_at)
    VALUES ($1,$2,$3,$4,$5,$6,$7, NOW() + ($8 || ' hours')::INTERVAL) RETURNING *
  `, [productId, variantId, organizerId, title, totalAmount, targetMembers, amountPerMember, durationHours]);
  return rows[0];
}

export async function addOrganizerAsMember(groupOrderId, organizerId, amount) {
  await db.query(`
    INSERT INTO group_order_members (group_order_id, user_id, amount, status)
    VALUES ($1,$2,$3,'pending')
  `, [groupOrderId, organizerId, amount]);
}

export async function findActiveById(id) {
  const { rows } = await db.query(
    `SELECT * FROM group_orders WHERE id = $1 AND status = 'open' AND expires_at > NOW()`,
    [id]
  );
  return rows[0] || null;
}

export async function upsertMemberPaid(groupOrderId, userId, amount, paymentMethod, ref) {
  await db.query(`
    INSERT INTO group_order_members (group_order_id, user_id, amount, payment_method, status, transaction_ref, paid_at)
    VALUES ($1,$2,$3,$4,'paid',$5,NOW())
    ON CONFLICT (group_order_id, user_id) DO UPDATE SET status='paid', payment_method=$4, transaction_ref=$5, paid_at=NOW()
  `, [groupOrderId, userId, amount, paymentMethod, ref]);
}

export async function incrementMembersAndAmount(groupOrderId, amountPerMember) {
  const { rows } = await db.query(`
    UPDATE group_orders SET
      current_members = current_members + 1,
      amount_collected = amount_collected + $1,
      status = CASE WHEN current_members + 1 >= target_members THEN 'funded' ELSE 'open' END
    WHERE id = $2 RETURNING *
  `, [amountPerMember, groupOrderId]);
  return rows[0];
}
