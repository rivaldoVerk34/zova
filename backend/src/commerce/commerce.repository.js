import crypto from 'crypto';
import { db } from '../config/database.js';
import { redis } from '../config/redis.js';

export async function findCachedCategories() {
  const cached = await redis.get('categories:all');
  return cached ? JSON.parse(cached) : null;
}

export async function findActiveCategories() {
  const { rows } = await db.query(`
    SELECT id, name, slug, icon_url, parent_id, sort_order
    FROM categories WHERE is_active = TRUE ORDER BY sort_order ASC
  `);
  return rows;
}

export async function cacheCategories(rows) {
  await redis.setex('categories:all', 3600, JSON.stringify(rows));
}

const SORT_MAP = {
  recent: 'p.created_at DESC',
  popular: 'p.total_sold DESC',
  rating: 'p.average_rating DESC',
  price_asc: 'p.base_price ASC',
  price_desc: 'p.base_price DESC',
};

export async function findProducts({ minPrice, maxPrice, categoryId, search, sortBy, limit, offset }) {
  const orderBy = SORT_MAP[sortBy] || SORT_MAP.recent;
  const { rows } = await db.query(`
    SELECT p.id, p.title, p.slug, p.images, p.base_price, p.compare_price,
           p.currency_code, p.average_rating, p.review_count, p.total_sold,
           p.is_digital, p.created_at,
           u.username as seller_username, u.display_name as seller_name,
           u.avatar_url as seller_avatar, u.is_verified as seller_verified,
           c.name as category_name, c.slug as category_slug,
           (SELECT json_agg(json_build_object('id',pv.id,'attributes',pv.attributes,'price',COALESCE(pv.price_override,p.base_price),'stock',pv.stock_quantity))
            FROM product_variants pv WHERE pv.product_id = p.id AND pv.is_available = TRUE) as variants
    FROM products p
    JOIN users u ON u.id = p.seller_id
    LEFT JOIN categories c ON c.id = p.category_id
    WHERE p.deleted_at IS NULL AND p.is_active = TRUE
      AND p.base_price BETWEEN $1 AND $2
      AND ($3::uuid IS NULL OR p.category_id = $3::uuid)
      AND ($4::text IS NULL OR to_tsvector('french', p.title || ' ' || COALESCE(p.description,'')) @@ plainto_tsquery('french', $4))
    ORDER BY ${orderBy}
    LIMIT $5 OFFSET $6
  `, [minPrice, maxPrice, categoryId, search, limit, offset]);
  return rows;
}

export async function countActiveProducts() {
  const { rows } = await db.query(`SELECT COUNT(*) FROM products WHERE deleted_at IS NULL AND is_active = TRUE`);
  return parseInt(rows[0].count);
}

export async function findCachedProduct(id) {
  const cached = await redis.get(`product:${id}`);
  return cached ? JSON.parse(cached) : null;
}

export async function findProductById(id) {
  const { rows } = await db.query(`
    SELECT p.*, u.username as seller_username, u.display_name as seller_name,
           u.avatar_url as seller_avatar, u.is_verified as seller_verified,
           c.name as category_name,
           (SELECT json_agg(json_build_object('id',pv.id,'sku',pv.sku,'attributes',pv.attributes,'price',COALESCE(pv.price_override,p.base_price),'stock',pv.stock_quantity,'image_url',pv.image_url))
            FROM product_variants pv WHERE pv.product_id = p.id AND pv.is_available = TRUE) as variants,
           (SELECT json_agg(json_build_object('id',r.id,'rating',r.rating,'title',r.title,'body',r.body,'created_at',r.created_at,'user',json_build_object('username',ru.username,'avatar_url',ru.avatar_url)))
            FROM reviews r JOIN users ru ON ru.id = r.user_id WHERE r.product_id = p.id AND r.is_hidden = FALSE ORDER BY r.created_at DESC LIMIT 5) as reviews
    FROM products p
    JOIN users u ON u.id = p.seller_id
    LEFT JOIN categories c ON c.id = p.category_id
    WHERE p.id = $1 AND p.deleted_at IS NULL
  `, [id]);
  return rows[0] || null;
}

export async function incrementProductViews(id) {
  await db.query(`UPDATE products SET views_count = views_count + 1 WHERE id = $1`, [id]);
}

export async function cacheProduct(id, data, ttlSeconds) {
  await redis.setex(`product:${id}`, ttlSeconds, JSON.stringify(data));
}

export async function createProduct(sellerId, data) {
  const { title, description, categoryId, basePrice, comparePrice, currencyCode, isDigital, images, tags, slug } = data;
  const { rows } = await db.query(`
    INSERT INTO products
      (seller_id, category_id, title, description, slug, images,
       base_price, compare_price, currency_code, is_digital, tags)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)
    RETURNING id, title, slug, base_price, currency_code, created_at
  `, [sellerId, categoryId || null, title, description || null, slug,
      JSON.stringify(images || []), basePrice, comparePrice || null,
      currencyCode || 'USD', isDigital || false, tags || []]);
  return rows[0];
}

export async function bumpSellerProductCounter(sellerId) {
  await db.query(`UPDATE user_profiles SET products_count = products_count + 1 WHERE user_id = $1`, [sellerId]);
}

export async function findOwnedProduct(productId, sellerId) {
  const { rows } = await db.query(`SELECT id FROM products WHERE id = $1 AND seller_id = $2`, [productId, sellerId]);
  return rows[0] || null;
}

export async function createVariant(productId, data) {
  const { sku, attributes, priceOverride, stockQuantity, weightKg, imageUrl } = data;
  const { rows } = await db.query(`
    INSERT INTO product_variants (product_id, sku, attributes, price_override, stock_quantity, weight_kg, image_url)
    VALUES ($1,$2,$3,$4,$5,$6,$7)
    RETURNING *
  `, [productId, sku, JSON.stringify(attributes || {}), priceOverride || null, stockQuantity, weightKg || null, imageUrl || null]);
  return rows[0];
}

export async function upsertReview(productId, userId, data) {
  const { rating, title, body } = data;
  const { rows } = await db.query(`
    INSERT INTO reviews (product_id, user_id, rating, title, body)
    VALUES ($1,$2,$3,$4,$5)
    ON CONFLICT (product_id, user_id) DO UPDATE SET rating=$3, title=$4, body=$5, created_at=NOW()
    RETURNING id, rating, title, body, created_at
  `, [productId, userId, rating, title || null, body || null]);
  return rows[0];
}

export async function recomputeProductRating(productId) {
  await db.query(`
    UPDATE products SET
      average_rating = (SELECT AVG(rating) FROM reviews WHERE product_id = $1 AND is_hidden = FALSE),
      review_count   = (SELECT COUNT(*)    FROM reviews WHERE product_id = $1 AND is_hidden = FALSE)
    WHERE id = $1
  `, [productId]);
}

export async function findActiveCart(userId) {
  const { rows } = await db.query(`
    SELECT id, items, coupon_code, discount_amount, currency_code, updated_at
    FROM carts WHERE user_id = $1 AND expires_at > NOW()
    ORDER BY updated_at DESC LIMIT 1
  `, [userId]);
  return rows[0] || null;
}

export async function findProductForCartLine(productId, variantId) {
  const { rows } = await db.query(`
    SELECT p.id, p.title, p.images, p.base_price, p.currency_code,
           pv.id as variant_id, pv.attributes, pv.price_override, pv.stock_quantity
    FROM products p
    LEFT JOIN product_variants pv ON pv.id = $2
    WHERE p.id = $1 AND p.is_active = TRUE AND p.deleted_at IS NULL
  `, [productId, variantId || null]);
  return rows[0] || null;
}

export async function findActiveProduct(productId) {
  const { rows } = await db.query(
    `SELECT id, base_price FROM products WHERE id = $1 AND is_active = TRUE AND deleted_at IS NULL`,
    [productId]
  );
  return rows[0] || null;
}

export async function findVariantStock(variantId, productId) {
  const { rows } = await db.query(
    `SELECT stock_quantity FROM product_variants WHERE id = $1 AND product_id = $2`,
    [variantId, productId]
  );
  return rows[0] || null;
}

export async function saveCartItems(cartId, userId, items) {
  if (cartId) {
    await db.query(
      `UPDATE carts SET items = $1, updated_at = NOW(), expires_at = NOW() + INTERVAL '7 days' WHERE id = $2`,
      [JSON.stringify(items), cartId]
    );
  } else {
    await db.query(`INSERT INTO carts (user_id, items) VALUES ($1, $2)`, [userId, JSON.stringify(items)]);
  }
}

export async function findUserAddress(addressId, userId) {
  const { rows } = await db.query(`SELECT * FROM user_addresses WHERE id = $1 AND user_id = $2`, [addressId, userId]);
  return rows[0] || null;
}

export async function findProductForOrder(productId, variantId) {
  const { rows } = await db.query(`
    SELECT p.id, p.title, p.images, p.base_price, p.seller_id, p.currency_code,
           pv.id as vid, pv.price_override, pv.stock_quantity, pv.attributes
    FROM products p
    LEFT JOIN product_variants pv ON pv.id = $2
    WHERE p.id = $1 AND p.is_active = TRUE AND p.deleted_at IS NULL
  `, [productId, variantId || null]);
  return rows[0] || null;
}

export async function createOrderWithItems(buyerId, sellerId, subtotal, currencyCode, addressId, addressSnapshot, orderItems) {
  return db.transaction(async (trx) => {
    const ord = await trx.query(`
      INSERT INTO orders (buyer_id, seller_id, subtotal, total_amount, currency_code, shipping_address_id, shipping_address_snap)
      VALUES ($1,$2,$3,$3,$4,$5,$6)
      RETURNING id, order_number, status, total_amount, created_at
    `, [buyerId, sellerId, subtotal, currencyCode || 'USD', addressId, addressSnapshot]);

    for (const oi of orderItems) {
      await trx.query(`
        INSERT INTO order_items (order_id, product_id, variant_id, quantity, unit_price, total_price, product_snapshot)
        VALUES ($1,$2,$3,$4,$5,$6,$7)
      `, [ord.rows[0].id, oi.product_id, oi.variant_id, oi.quantity, oi.unit_price, oi.total_price, oi.product_snapshot]);

      if (oi.variant_id) {
        await trx.query(`UPDATE product_variants SET stock_quantity = stock_quantity - $1 WHERE id = $2`, [oi.quantity, oi.variant_id]);
      }
      await trx.query(`UPDATE products SET total_sold = total_sold + $1 WHERE id = $2`, [oi.quantity, oi.product_id]);
    }

    await trx.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body) VALUES ($1,$2,'order_update',$3,'order','Nouvelle commande',$4)`,
      [sellerId, buyerId, ord.rows[0].id, `Commande ${ord.rows[0].order_number} reçue`]
    );

    return ord.rows[0];
  });
}

export async function findMyOrders(buyerId, limit, offset) {
  const { rows } = await db.query(`
    SELECT o.id, o.order_number, o.status, o.total_amount, o.currency_code,
           o.tracking_number, o.carrier, o.created_at, o.delivered_at,
           json_agg(json_build_object('id',oi.id,'product_snapshot',oi.product_snapshot,'quantity',oi.quantity,'unit_price',oi.unit_price)) as items
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.buyer_id = $1
    GROUP BY o.id ORDER BY o.created_at DESC
    LIMIT $2 OFFSET $3
  `, [buyerId, limit, offset]);
  return rows;
}

export async function findOrderById(orderId, userId) {
  const { rows } = await db.query(`
    SELECT o.*, json_agg(json_build_object('id',oi.id,'product_id',oi.product_id,'quantity',oi.quantity,'unit_price',oi.unit_price,'total_price',oi.total_price,'product_snapshot',oi.product_snapshot)) as items
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.id = $1 AND (o.buyer_id = $2 OR o.seller_id = $2)
    GROUP BY o.id
  `, [orderId, userId]);
  return rows[0] || null;
}

// Libère les fonds en escrow d'une commande vers le vendeur — appelé quand
// l'acheteur confirme avoir reçu sa commande. Verrou de ligne sur le hold pour
// empêcher une double-libération en cas de double-clic/requête concurrente.
// Holds en attente depuis plus de 7 jours : éligibles à la libération automatique
// (l'acheteur n'a ni confirmé ni contesté dans le délai imparti).
// Signale un litige : passe le hold de 'held' à 'disputed'. Bloque de fait la
// confirmation manuelle ET l'auto-release (le worker ne cible que status='held').
export async function fileDispute(orderId, buyerId, reason) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE order_id = $1 AND buyer_id = $2 FOR UPDATE`,
      [orderId, buyerId]
    );
    const hold = rows[0];
    if (!hold) return { found: false };
    if (hold.status !== 'held') return { found: true, filed: false, status: hold.status };

    await trx.query(`UPDATE escrow_holds SET status = 'disputed' WHERE id = $1`, [hold.id]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'disputed', $2)`,
      [orderId, `Litige signalé par l'acheteur : ${reason}`]
    );
    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1,$1,'order_update',$2,'order','Litige signalé',$3)
    `, [hold.seller_id, orderId, `Un litige a été ouvert sur une commande : ${reason}`]);

    return { found: true, filed: true };
  });
}

export async function findDisputedHolds() {
  const { rows } = await db.query(`
    SELECT eh.*, o.order_number, o.total_amount
    FROM escrow_holds eh
    JOIN orders o ON o.id = eh.order_id
    WHERE eh.status = 'disputed'
    ORDER BY eh.updated_at ASC
  `);
  return rows;
}

// Résolution admin : 'refund' passe le hold en 'refunded' (rien crédité au vendeur,
// remboursement effectif hors-système pour l'instant) ; 'release' repasse en 'held'
// pour laisser le cycle normal (confirmation ou auto-release) reprendre son cours.
export async function resolveDispute(holdId, decision, adminId) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE id = $1 AND status = 'disputed' FOR UPDATE`,
      [holdId]
    );
    const hold = rows[0];
    if (!hold) return { found: false };

    if (decision === 'refund') {
      await trx.query(`UPDATE escrow_holds SET status = 'refunded' WHERE id = $1`, [hold.id]);
      await trx.query(`UPDATE orders SET status = 'refunded' WHERE id = $1`, [hold.order_id]);
      await trx.query(
        `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'refunded', 'Litige résolu : remboursement validé par un admin')`,
        [hold.order_id]
      );
      await trx.query(`
        INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
        VALUES ($1,$1,'order_update',$2,'order','Litige résolu : remboursement',$3)
      `, [hold.buyer_id, hold.order_id, 'Ton litige a été validé, le remboursement est en cours de traitement.']);
    } else {
      await trx.query(`UPDATE escrow_holds SET status = 'released', released_at = NOW(), updated_at = NOW() WHERE id = $1`, [hold.id]);
      await trx.query(`UPDATE orders SET status = 'completed', updated_at = NOW() WHERE id = $1`, [hold.order_id]);
      await trx.query(
        `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'completed', 'Litige résolu : libération des fonds au vendeur validée par l''administrateur')`,
        [hold.order_id]
      );

      const totalAmount = parseFloat(hold.amount);
      const PLATFORM_FEE_RATE = 0.05;
      const platformFee = Math.round(totalAmount * PLATFORM_FEE_RATE * 100) / 100;
      const sellerPayout = Math.max(0, totalAmount - platformFee);

      await trx.query(
        `INSERT INTO wallet_balances (user_id, balance, currency, updated_at)
         VALUES ($1, $2, 'XOF', NOW())
         ON CONFLICT (user_id, currency) DO UPDATE
         SET balance = wallet_balances.balance + EXCLUDED.balance, updated_at = NOW()`,
        [hold.seller_id, sellerPayout]
      );

      // Références uniques JS — jamais interpolées en SQL brut
      const commRef = `COMM-DISPUTE-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
      const payRef  = `PAYOUT-DISPUTE-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;

      await trx.query(
        `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
         VALUES ($1, $2, $3, 'platform_fee', $4, 'XOF', 'completed', 'dispute_arbitration_fee')`,
        [hold.seller_id, hold.order_id, commRef, platformFee]
      );

      await trx.query(
        `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
         VALUES ($1, $2, $3, 'escrow_release', $4, 'XOF', 'completed', 'dispute_seller_payout')`,
        [hold.seller_id, hold.order_id, payRef, sellerPayout]
      );

      // Enregistrement revenu plateforme (audit comptable)
      await trx.query(
        `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
         VALUES ('escrow_commission', $1, $2, 'XOF', $3)`,
        [hold.order_id, platformFee, JSON.stringify({ reason: 'dispute_resolution', rate: 0.05 })]
      );

      await trx.query(`
        INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
        VALUES ($1,$1,'sale',$2,'order','Litige résolu : Fonds débloqués ! 💰',$3)
      `, [hold.seller_id, hold.order_id, `Le litige a été tranché en votre faveur. ${sellerPayout} FCFA ont été crédités à votre solde (commission 5%: ${platformFee} FCFA).`]);
    }

    return { found: true, decision };
  });
}

// Génère un jeton QR opaque à usage unique, expirant dans 15 minutes — pensé pour
// une remise en main propre immédiate, pas pour rester valide indéfiniment.
// Seul le vendeur propriétaire du hold peut générer un QR pour celui-ci.
export async function generateEscrowQrToken(holdId, sellerId) {
  const { rows } = await db.query(
    `SELECT id FROM escrow_holds WHERE id = $1 AND seller_id = $2 AND status = 'held'`,
    [holdId, sellerId]
  );
  if (!rows[0]) return { found: false };

  const token = `ZOVA-ESCROW-${crypto.randomUUID().replace(/-/g, '')}`;
  await db.query(
    `UPDATE escrow_holds SET qr_token = $1, qr_token_expires_at = NOW() + INTERVAL '15 minutes' WHERE id = $2`,
    [token, holdId]
  );
  return { found: true, token };
}

// Vérifie le jeton (existe, non expiré, hold toujours 'held'), confirme que le
// SCANNEUR est bien l'acheteur du hold (pas juste quelqu'un ayant vu le QR),
// puis libère les fonds — jeton consommé (mis à NULL) dans la même transaction.
export async function verifyAndReleaseQrToken(qrToken, buyerId) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE qr_token = $1 FOR UPDATE`,
      [qrToken]
    );
    const hold = rows[0];
    if (!hold) return { found: false };
    if (hold.status !== 'held') return { found: true, released: false, reason: 'ALREADY_RESOLVED' };
    if (!hold.qr_token_expires_at || new Date(hold.qr_token_expires_at) < new Date()) {
      return { found: true, released: false, reason: 'EXPIRED' };
    }
    if (hold.buyer_id !== buyerId) {
      return { found: true, released: false, reason: 'NOT_BUYER' };
    }

    await trx.query(
      `UPDATE escrow_holds SET status = 'released', released_at = NOW(), qr_token = NULL, qr_token_expires_at = NULL WHERE id = $1`,
      [hold.id]
    );
    await trx.query(`
      INSERT INTO creator_wallets (user_id, pending_balance, total_earned)
      VALUES ($1, $2, $2)
      ON CONFLICT (user_id) DO UPDATE SET
        pending_balance = creator_wallets.pending_balance + $2,
        total_earned    = creator_wallets.total_earned + $2,
        updated_at      = NOW()
    `, [hold.seller_id, hold.amount]);
    await trx.query(`UPDATE orders SET status = 'delivered' WHERE id = $1`, [hold.order_id]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'delivered', 'Remise en main propre confirmée via QR Code')`,
      [hold.order_id]
    );

    return { found: true, released: true, amount: hold.amount };
  });
}

export async function findExpiredEscrowHolds() {
  const { rows } = await db.query(`
    SELECT id, order_id, seller_id, buyer_id, amount
    FROM escrow_holds
    WHERE status = 'held' AND created_at < NOW() - INTERVAL '7 days'
  `);
  return rows;
}

// Libération déclenchée par le système (worker), pas par l'acheteur — même logique
// que releaseEscrow mais sans vérification buyer_id puisqu'il n'y a pas de requête HTTP.
export async function releaseEscrowSystem(holdId) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE id = $1 AND status = 'held' FOR UPDATE`,
      [holdId]
    );
    const hold = rows[0];
    if (!hold) return { released: false };

    const totalAmount = parseFloat(hold.amount);
    const PLATFORM_FEE_RATE = 0.05;
    const platformFee = Math.round(totalAmount * PLATFORM_FEE_RATE * 100) / 100;
    const sellerPayout = Math.max(0, totalAmount - platformFee);

    await trx.query(
      `UPDATE escrow_holds SET status = 'released', released_at = NOW() WHERE id = $1`,
      [hold.id]
    );

    // Créditer le solde DISPONIBLE du vendeur dans creator_wallets
    await trx.query(`
      INSERT INTO creator_wallets (user_id, available_balance, total_earned)
      VALUES ($1, $2, $2)
      ON CONFLICT (user_id) DO UPDATE SET
        available_balance = creator_wallets.available_balance + $2,
        total_earned      = creator_wallets.total_earned + $2,
        updated_at        = NOW()
    `, [hold.seller_id, sellerPayout]);

    // Créditer aussi wallet_balances (XOF) — ON CONFLICT sur (user_id, currency)
    await trx.query(`
      INSERT INTO wallet_balances (user_id, balance, currency, updated_at)
      VALUES ($1, $2, 'XOF', NOW())
      ON CONFLICT (user_id, currency) DO UPDATE
      SET balance = wallet_balances.balance + EXCLUDED.balance, updated_at = NOW()
    `, [hold.seller_id, sellerPayout]);

    // Références uniques JS — jamais interpolées en SQL brut
    const autoCommRef  = `COMM-AUTO-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
    const autoPayRef   = `PAYOUT-AUTO-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;

    // Enregistrer commission plateforme
    await trx.query(
      `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'platform_fee', $4, 'XOF', 'completed', 'escrow_auto_release_commission')`,
      [hold.seller_id, hold.order_id, autoCommRef, platformFee]
    );

    // Enregistrer déblocage vendeur
    await trx.query(
      `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'escrow_release', $4, 'XOF', 'completed', 'escrow_auto_release')`,
      [hold.seller_id, hold.order_id, autoPayRef, sellerPayout]
    );

    // Enregistrement revenu plateforme (audit comptable)
    await trx.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
       VALUES ('escrow_commission', $1, $2, 'XOF', $3)`,
      [hold.order_id, platformFee, JSON.stringify({ reason: 'auto_release_7d', rate: 0.05 })]
    );

    await trx.query(`UPDATE orders SET status = 'delivered' WHERE id = $1`, [hold.order_id]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'delivered', 'Libération automatique après 7 jours sans litige (Commission 5% prélevée)')`,
      [hold.order_id]
    );

    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1,$1,'order_update',$2,'order','Fonds libérés 🎉',$3)
    `, [hold.seller_id, hold.order_id, `Le paiement de ${sellerPayout} a été libéré automatiquement vers votre solde disponible (Commission plateforme 5%: ${platformFee}).`]);

    return { released: true };
  });
}

export async function releaseEscrow(orderId, buyerId) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM escrow_holds WHERE order_id = $1 AND buyer_id = $2 FOR UPDATE`,
      [orderId, buyerId]
    );
    const hold = rows[0];
    if (!hold) return { found: false };
    if (hold.status !== 'held') return { found: true, released: false, status: hold.status };

    await trx.query(
      `UPDATE escrow_holds SET status = 'released', released_at = NOW() WHERE id = $1`,
      [hold.id]
    );

    await trx.query(`
      INSERT INTO creator_wallets (user_id, pending_balance, total_earned)
      VALUES ($1, $2, $2)
      ON CONFLICT (user_id) DO UPDATE SET
        pending_balance = creator_wallets.pending_balance + $2,
        total_earned    = creator_wallets.total_earned + $2,
        updated_at      = NOW()
    `, [hold.seller_id, hold.amount]);

    await trx.query(`UPDATE orders SET status = 'delivered' WHERE id = $1`, [orderId]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'delivered', 'Réception confirmée par l''acheteur — fonds libérés')`,
      [orderId]
    );

    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1,$1,'order_update',$2,'order','Fonds libérés 🎉',$3)
    `, [hold.seller_id, orderId, `Le paiement de ${hold.amount} a été libéré vers ton portefeuille.`]);

    return { found: true, released: true, amount: hold.amount };
  });
}

// Annule une commande 'pending' appartenant à l'acheteur, remet le stock des
// variantes concernées. Verrou de ligne pour éviter une annulation concurrente
// avec un changement de statut ailleurs (ex: paiement qui vient d'être approuvé).
export async function cancelOrder(orderId, buyerId) {
  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT id, status FROM orders WHERE id = $1 AND buyer_id = $2 FOR UPDATE`,
      [orderId, buyerId]
    );
    const order = rows[0];
    if (!order) return { found: false };
    if (order.status !== 'pending') return { found: true, cancellable: false };

    const items = await trx.query(
      `SELECT variant_id, quantity FROM order_items WHERE order_id = $1 AND variant_id IS NOT NULL`,
      [orderId]
    );
    for (const item of items.rows) {
      await trx.query(
        `UPDATE product_variants SET stock_quantity = stock_quantity + $1 WHERE id = $2`,
        [item.quantity, item.variant_id]
      );
    }

    await trx.query(`UPDATE orders SET status = 'cancelled' WHERE id = $1`, [orderId]);
    await trx.query(
      `INSERT INTO order_status_history (order_id, status, note) VALUES ($1, 'cancelled', 'Annulée par l''acheteur')`,
      [orderId]
    );

    return { found: true, cancellable: true };
  });
}

export async function findActiveCoupon(code) {
  const { rows } = await db.query(`
    SELECT * FROM coupons
    WHERE UPPER(code) = $1 AND is_active = TRUE
      AND valid_from <= NOW()
      AND (valid_until IS NULL OR valid_until >= NOW())
      AND (max_uses IS NULL OR used_count < max_uses)
  `, [code]);
  return rows[0] || null;
}

export async function findProductPrice(productId) {
  const { rows } = await db.query(`SELECT base_price FROM products WHERE id = $1`, [productId]);
  return rows[0] || null;
}

export async function applyCouponToCart(cartId, code, discount) {
  await db.query(
    `UPDATE carts SET coupon_code = $1, discount_amount = $2, updated_at = NOW() WHERE id = $3`,
    [code, discount, cartId]
  );
}

export async function findActiveFlashSales() {
  const { rows } = await db.query(`
    SELECT
      fs.id, fs.discount_percent, fs.sale_price, fs.original_price,
      fs.stock_limit, fs.sold_count, fs.ends_at, fs.starts_at,
      p.id as product_id, p.title, p.images, p.slug,
      u.username as seller_username, u.id as seller_id
    FROM flash_sales fs
    JOIN products p ON p.id = fs.product_id
    JOIN users u ON u.id = fs.seller_id
    WHERE fs.is_active = TRUE
      AND fs.ends_at > NOW()
      AND fs.starts_at <= NOW()
      AND fs.sold_count < fs.stock_limit
    ORDER BY fs.ends_at ASC
    LIMIT 20
  `);
  return rows;
}

export async function createFlashSale(sellerId, data) {
  const { productId, originalPrice, salePrice, discountPercent, stockLimit, durationHours } = data;
  const { rows } = await db.query(`
    INSERT INTO flash_sales (seller_id, product_id, original_price, sale_price, discount_percent, stock_limit, ends_at)
    VALUES ($1, $2, $3, $4, $5, $6, NOW() + ($7 || ' hours')::INTERVAL)
    RETURNING *
  `, [sellerId, productId, originalPrice, salePrice, discountPercent, stockLimit, durationHours]);
  return rows[0];
}

export async function findVariantWithProduct(variantId) {
  const { rows } = await db.query(
    `SELECT product_id, stock_quantity FROM product_variants WHERE id = $1`,
    [variantId]
  );
  return rows[0] || null;
}

export async function updateCartItemQty(userId, productId, variantId, qty) {
  const cart = await findActiveCart(userId);
  if (!cart) return null;

  const items = cart.items || [];
  const idx = items.findIndex(i => i.product_id === productId && i.variant_id === (variantId || null));
  if (idx < 0) return null;

  items[idx].qty = qty;
  await saveCartItems(cart.id, userId, items);
  return items;
}

export async function clearCartItems(userId) {
  const cart = await findActiveCart(userId);
  if (!cart) return;
  await db.query(`DELETE FROM carts WHERE id = $1`, [cart.id]);
}

export async function findProductImages(productId, sellerId) {
  const { rows } = await db.query(
    `SELECT id, images FROM products WHERE id = $1 AND seller_id = $2`,
    [productId, sellerId]
  );
  return rows[0] || null;
}

export async function appendProductImages(productId, newImageUrls) {
  const { rows } = await db.query(`
    UPDATE products
    SET images = images || $1::jsonb
    WHERE id = $2
    RETURNING images
  `, [JSON.stringify(newImageUrls), productId]);
  return rows[0]?.images || [];
}

export async function updateProductFields(productId, sellerId, fields) {
  const allowedColumns = {
    title: 'title', description: 'description', basePrice: 'base_price',
    comparePrice: 'compare_price', categoryId: 'category_id', tags: 'tags', isActive: 'is_active',
  };

  const sets = [];
  const values = [];
  let idx = 1;

  for (const [key, column] of Object.entries(allowedColumns)) {
    if (fields[key] !== undefined) {
      sets.push(`${column} = $${idx++}`);
      values.push(fields[key]);
    }
  }

  if (sets.length === 0) return null;

  values.push(productId, sellerId);
  const { rows } = await db.query(`
    UPDATE products SET ${sets.join(', ')}, updated_at = NOW()
    WHERE id = $${idx++} AND seller_id = $${idx}
    RETURNING id, title, slug, base_price, currency_code, updated_at
  `, values);
  return rows[0] || null;
}

export async function softDeleteProduct(productId, sellerId) {
  const { rowCount } = await db.query(
    `UPDATE products SET deleted_at = NOW(), is_active = FALSE WHERE id = $1 AND seller_id = $2`,
    [productId, sellerId]
  );
  return rowCount > 0;
}
