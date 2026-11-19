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

// Rejoint un groupe de façon atomique et sûre :
//  1) verrou de ligne sur le groupe, revérification du seuil DANS la transaction
//  2) le upsert membre indique si c'était une VRAIE nouvelle adhésion (pas un
//     rejoin d'un membre déjà payé) — les compteurs ne bougent que dans ce cas,
//     sinon un même utilisateur pourrait gonfler current_members en spammant /join
//  3) la mise à jour des compteurs est gardée par WHERE current_members < target_members,
//     donc deux requêtes concurrentes au dernier slot ne peuvent jamais dépasser la cible
export async function joinGroupOrderAtomic(groupOrderId, userId, amountPerMember, paymentMethod, ref) {
  return db.transaction(async (trx) => {
    const { rows: goRows } = await trx.query(
      `SELECT * FROM group_orders WHERE id = $1 AND status = 'open' AND expires_at > NOW() FOR UPDATE`,
      [groupOrderId]
    );
    const go = goRows[0];
    if (!go) return { found: false };
    if (go.current_members >= go.target_members) return { found: true, full: true };

    const existing = await trx.query(
      `SELECT status FROM group_order_members WHERE group_order_id = $1 AND user_id = $2`,
      [groupOrderId, userId]
    );
    const alreadyPaid = existing.rows[0]?.status === 'paid';

    await trx.query(`
      INSERT INTO group_order_members (group_order_id, user_id, amount, payment_method, status, transaction_ref, paid_at)
      VALUES ($1,$2,$3,$4,'paid',$5,NOW())
      ON CONFLICT (group_order_id, user_id) DO UPDATE SET status='paid', payment_method=$4, transaction_ref=$5, paid_at=NOW()
    `, [groupOrderId, userId, amountPerMember, paymentMethod, ref]);

    // Un membre déjà payé qui rejoue /join ne doit JAMAIS recompter — sinon un seul
    // utilisateur pourrait gonfler artificiellement le groupe en spammant l'appel.
    if (alreadyPaid) {
      return { found: true, full: false, alreadyMember: true, groupOrder: go };
    }

    const { rows: updated } = await trx.query(`
      UPDATE group_orders SET
        current_members = current_members + 1,
        amount_collected = amount_collected + $1,
        status = CASE WHEN current_members + 1 >= target_members THEN 'funded' ELSE 'open' END
      WHERE id = $2 AND current_members < target_members
      RETURNING *
    `, [amountPerMember, groupOrderId]);

    // Garde-fou théorique : le verrou FOR UPDATE plus haut rend ce cas impossible en
    // pratique, mais on ne suppose jamais qu'une UPDATE a réussi sans le vérifier.
    if (!updated[0]) return { found: true, full: true };

    return { found: true, full: false, alreadyMember: false, groupOrder: updated[0] };
  });
}
