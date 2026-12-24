import { db } from '../config/database.js';

export async function findActive() {
  const { rows } = await db.query(`
    SELECT a.*, p.title as product_title, p.images as product_images,
           u.username as seller_username,
           (SELECT COUNT(*) FROM standalone_auction_bids WHERE auction_id = a.id) as bid_count
    FROM auctions a
    JOIN products p ON p.id = a.product_id
    JOIN users u ON u.id = a.seller_id
    WHERE a.status = 'active' AND a.ends_at > NOW()
    ORDER BY a.ends_at ASC
  `);
  return rows;
}

export async function findById(id) {
  const { rows } = await db.query(`
    SELECT a.*, p.title as product_title, p.images as product_images,
           u.username as seller_username
    FROM auctions a
    JOIN products p ON p.id = a.product_id
    JOIN users u ON u.id = a.seller_id
    WHERE a.id = $1
  `, [id]);
  return rows[0] || null;
}

export async function findBids(auctionId) {
  const { rows } = await db.query(
    `SELECT * FROM standalone_auction_bids WHERE auction_id = $1 ORDER BY created_at DESC LIMIT 20`,
    [auctionId]
  );
  return rows;
}

export async function findActiveById(id) {
  const { rows } = await db.query(
    `SELECT * FROM auctions WHERE id = $1 AND status = 'active' AND ends_at > NOW()`,
    [id]
  );
  return rows[0] || null;
}

export async function findOwnedProduct(productId, sellerId) {
  const { rows } = await db.query(
    'SELECT id, title FROM products WHERE id=$1 AND seller_id=$2',
    [productId, sellerId]
  );
  return rows[0] || null;
}

export async function create(data) {
  const { sellerId, productId, title, startingPrice, minIncrement, durationMinutes } = data;
  const { rows } = await db.query(`
    INSERT INTO auctions (seller_id, product_id, title, starting_price, current_price, min_increment, ends_at)
    VALUES ($1,$2,$3,$4,$4,$5,NOW()+($6||' minutes')::INTERVAL) RETURNING *
  `, [sellerId, productId, title, startingPrice, minIncrement, durationMinutes]);
  return rows[0];
}

// Version atomique : verrou de ligne + lecture/validation/écriture dans une
// seule transaction, pour éliminer la race condition entre enchères concurrentes.
export async function placeBidTransactional(auctionId, bidderId, bidderUsername, amount) {
  const numericAmount = Number(amount);
  if (!Number.isFinite(numericAmount) || numericAmount <= 0) {
    const err = new Error('Montant invalide');
    err.code = 'INVALID_AMOUNT';
    throw err;
  }

  return db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM auctions WHERE id = $1 AND status = 'active' AND ends_at > NOW() FOR UPDATE`,
      [auctionId]
    );
    const auction = rows[0];
    if (!auction) {
      const err = new Error('Enchère terminée');
      err.code = 'AUCTION_ENDED';
      throw err;
    }

    if (auction.seller_id === bidderId) {
      const err = new Error('Tu ne peux pas enchérir sur ta propre vente');
      err.code = 'OWN_AUCTION';
      throw err;
    }

    const minBid = parseFloat(auction.current_price) + parseFloat(auction.min_increment);
    if (numericAmount < minBid) {
      const err = new Error(`Minimum: $${minBid.toFixed(2)}`);
      err.code = 'BID_TOO_LOW';
      throw err;
    }

    await trx.query(
      `INSERT INTO standalone_auction_bids (auction_id, bidder_id, bidder_username, amount) VALUES ($1,$2,$3,$4)`,
      [auctionId, bidderId, bidderUsername, numericAmount]
    );

    // Anti-sniping ("soft close") : si l'enchère se termine dans moins de 2 minutes,
    // on prolonge pour laisser une vraie chance de réagir — pratique standard du secteur
    // (Christie's : 3 min, eBay teste actuellement 2 min). Calculé de façon atomique dans
    // la même requête verrouillée, pas de round-trip supplémentaire.
    const updated = await trx.query(`
      UPDATE auctions SET
        current_price = $1,
        winner_id = $2,
        winner_username = $3,
        bid_count = bid_count + 1,
        ends_at = CASE
          WHEN ends_at - NOW() < INTERVAL '2 minutes' THEN NOW() + INTERVAL '2 minutes'
          ELSE ends_at
        END
      WHERE id = $4
      RETURNING *
    `, [numericAmount, bidderId, bidderUsername, auctionId]);

    return {
      auction: updated.rows[0],
      previousWinnerId: auction.winner_id,
      extended: updated.rows[0].ends_at.getTime() > new Date(auction.ends_at).getTime(),
    };
  });
}

export async function notifyOutbid(recipientId, actorUsername, auctionId, newAmount) {
  await db.query(`
    INSERT INTO notifications (recipient_id, type, entity_id, entity_type, title, body)
    VALUES ($1, 'auction_outbid', $2, 'auction', 'Vous avez été surenchéri', $3)
  `, [recipientId, auctionId, `${actorUsername} a proposé $${newAmount}. Enchérissez à nouveau pour rester en tête !`]);
}

export async function findEndableAuctions() {
  const { rows } = await db.query(
    `SELECT * FROM auctions WHERE status = 'active' AND ends_at <= NOW()`
  );
  return rows;
}

export async function findProductForAuction(productId) {
  const { rows } = await db.query(
    `SELECT id, title, images FROM products WHERE id = $1`,
    [productId]
  );
  return rows[0] || null;
}

export async function closeAuctionWithOrder(auction, product) {
  return db.transaction(async (trx) => {
    await trx.query(`UPDATE auctions SET status = 'ended' WHERE id = $1`, [auction.id]);

    if (!auction.winner_id) return null;

    const order = await trx.query(`
      INSERT INTO orders (buyer_id, seller_id, subtotal, total_amount, currency_code)
      VALUES ($1, $2, $3, $3, 'USD')
      RETURNING id, order_number, status, total_amount, created_at
    `, [auction.winner_id, auction.seller_id, auction.current_price]);

    await trx.query(`
      INSERT INTO order_items (order_id, product_id, quantity, unit_price, total_price, product_snapshot)
      VALUES ($1, $2, 1, $3, $3, $4)
    `, [
      order.rows[0].id, auction.product_id, auction.current_price,
      JSON.stringify({ title: product?.title || auction.title, images: product?.images || [], source: 'auction' }),
    ]);

    // Enregistrer la commission d'adjudication (8% standard, 5% Vendeur Certifié Or)
    const sellerSubRes = await trx.query(
      `SELECT 1 FROM seller_subscriptions WHERE seller_id = $1 AND status = 'active' AND next_billing_at > NOW()`,
      [auction.seller_id]
    ).catch(() => ({ rows: [] }));
    const commissionRate = sellerSubRes.rows.length > 0 ? 0.05 : 0.08;
    const commissionAmount = +(Number(auction.current_price) * commissionRate).toFixed(2);
    if (commissionAmount > 0) {
      await trx.query(
        `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
         VALUES ('auction_commission', $1, $2, 'XOF', jsonb_build_object('description', $3::text))`,
        [
          order.rows[0].id,
          commissionAmount,
          `Commission enchère (${Math.round(commissionRate * 100)}%) sur ${auction.title}`,
        ]
      ).catch(() => {});
    }

    await trx.query(`
      INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
      VALUES ($1, $1, 'order_update', $2, 'order', 'Enchère remportée 🎉', $3)
    `, [
      auction.winner_id, order.rows[0].id,
      `Tu as remporté "${auction.title}" pour ${auction.current_price}$. Passe au paiement dans Mes Commandes.`,
    ]);

    return order.rows[0];
  });
}

export async function closeAuctionWithoutWinner(auctionId) {
  await db.query(`UPDATE auctions SET status = 'ended' WHERE id = $1`, [auctionId]);
}
