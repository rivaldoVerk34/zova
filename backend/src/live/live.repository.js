import { creditPending } from '../wallet/wallet.service.js';
import { db } from '../config/database.js';
import { redis } from '../config/redis.js';

const LIVE_LIST_QUERY = `
  SELECT
    ls.id, ls.title, ls.description, ls.thumbnail_url, ls.playback_url, ls.hls_url,
    ls.status, ls.viewer_count, ls.peak_viewers, ls.total_viewers, ls.category,
    ls.allow_chat, ls.allow_gifts, ls.started_at, ls.pinned_product_id,
    u.id AS creator_id, u.username AS creator, u.display_name AS creator_name,
    u.avatar_url AS creator_avatar, u.is_verified AS verified,
    p.followers_count AS creator_followers,
    pr.title AS product_name, pr.base_price AS product_price, pv.stock_quantity AS product_stock
  FROM live_streams ls
  JOIN users u ON u.id = ls.creator_id
  LEFT JOIN user_profiles p ON p.user_id = ls.creator_id
  LEFT JOIN products pr ON pr.id = ls.pinned_product_id AND pr.deleted_at IS NULL
  LEFT JOIN product_variants pv ON pv.product_id = pr.id AND pv.is_available = TRUE
`;

export async function findCachedActiveLives() {
  const cached = await redis.get('live:active');
  return cached ? JSON.parse(cached) : null;
}

export async function findActiveLives() {
  const { rows } = await db.query(`
    ${LIVE_LIST_QUERY}
    WHERE ls.status = 'live' AND u.status = 'active'
    ORDER BY ls.viewer_count DESC
    LIMIT 20
  `);
  return rows;
}

export async function cacheActiveLives(lives) {
  await redis.setex('live:active', 15, JSON.stringify(lives));
}

export async function invalidateActiveLivesCache() {
  await redis.del('live:active');
}

export async function endActiveStreamsByCreator(creatorId) {
  await db.query(`
    UPDATE live_streams
    SET status = 'ended', ended_at = NOW(),
        duration_seconds = EXTRACT(EPOCH FROM (NOW() - started_at))::INTEGER
    WHERE creator_id = $1 AND status = 'live'
  `, [creatorId]);
}

export async function createStream(creatorId, data) {
  const { title, description, streamKey, rtmpUrl, playbackUrl, hlsUrl, category, productId } = data;
  const { rows } = await db.query(`
    INSERT INTO live_streams
      (creator_id, title, description, stream_key, rtmp_url, playback_url, hls_url,
       category, pinned_product_id, status, started_at)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'live', NOW())
    RETURNING id, title, stream_key, rtmp_url, playback_url, hls_url, status, started_at
  `, [creatorId, title, description || null, streamKey, rtmpUrl, playbackUrl, hlsUrl, category, productId || null]);
  return rows[0];
}

export async function findLiveById(id) {
  const { rows } = await db.query(`
    SELECT
      ls.*,
      u.username AS creator, u.display_name AS creator_name,
      u.avatar_url AS creator_avatar, u.is_verified AS verified,
      p.followers_count AS creator_followers,
      pr.title AS product_name, pr.base_price AS product_price, pv.stock_quantity AS product_stock
    FROM live_streams ls
    JOIN users u ON u.id = ls.creator_id
    LEFT JOIN user_profiles p ON p.user_id = ls.creator_id
    LEFT JOIN products pr ON pr.id = ls.pinned_product_id
    LEFT JOIN product_variants pv ON pv.product_id = pr.id AND pv.is_available = TRUE
    WHERE ls.id = $1
  `, [id]);
  return rows[0] || null;
}


export async function findStreamOwnedByUser(id, creatorId) {
  const { rows } = await db.query(`SELECT id, creator_id FROM live_streams WHERE id = $1`, [id]);
  if (!rows[0]) return { found: false, owned: false };
  return { found: true, owned: rows[0].creator_id === creatorId, row: rows[0] };
}

// Vérifie qu'un live 'live' avec ce stream_key (canal Agora demandé) appartient
// bien à creatorId — utilisé pour empêcher qu'un utilisateur obtienne un token
// 'publisher' sur le canal de diffusion de quelqu'un d'autre.
export async function findLiveByStreamKeyOwnedByUser(streamKey, creatorId) {
  const { rows } = await db.query(
    `SELECT id, creator_id FROM live_streams WHERE stream_key = $1 AND status = 'live'`,
    [streamKey]
  );
  if (!rows[0]) return { found: false, owned: false };
  return { found: true, owned: rows[0].creator_id === creatorId };
}

export async function endStream(id) {
  const { rows } = await db.query(`
    UPDATE live_streams
    SET status = 'ended', ended_at = NOW(),
        duration_seconds = EXTRACT(EPOCH FROM (NOW() - started_at))::INTEGER
    WHERE id = $1
    RETURNING id, status, ended_at, duration_seconds, total_viewers, gifts_revenue, sales_revenue
  `, [id]);
  return rows[0];
}

export async function deleteViewersCache(id) {
  await redis.del(`live:viewers:${id}`);
}

export async function findLiveStreamForChat(id) {
  const { rows } = await db.query(
    `SELECT id, allow_chat FROM live_streams WHERE id = $1 AND status = 'live'`,
    [id]
  );
  return rows[0] || null;
}

export async function insertChatMessage(streamId, userId, content, type = 'message', metadata = null) {
  const { rows } = await db.query(`
    INSERT INTO live_chat_messages (stream_id, user_id, content, type, metadata)
    VALUES ($1, $2, $3, $4, $5)
    RETURNING id, content, type, created_at
  `, [streamId, userId, content, type, metadata ? JSON.stringify(metadata) : null]);
  return rows[0];
}

export async function findChatHistory(streamId, limit = 50) {
  const { rows } = await db.query(`
    SELECT
      m.id, m.content, m.type, m.metadata, m.is_pinned, m.created_at,
      u.username AS user, u.avatar_url AS avatar, u.is_verified AS verified
    FROM live_chat_messages m
    JOIN users u ON u.id = m.user_id
    WHERE m.stream_id = $1 AND m.is_deleted = FALSE
    ORDER BY m.created_at DESC
    LIMIT $2
  `, [streamId, limit]);
  return rows.reverse();
}

export async function findCachedGifts() {
  const cached = await redis.get('gifts:list');
  return cached ? JSON.parse(cached) : null;
}

export async function findActiveGifts() {
  const { rows } = await db.query(`
    SELECT id, name, emoji, animation_url, thumbnail_url,
           animation_type, coin_cost, creator_revenue_pct, sort_order
    FROM virtual_gifts
    WHERE is_active = TRUE
    ORDER BY sort_order ASC
  `);
  return rows;
}

export async function cacheGifts(rows) {
  await redis.setex('gifts:list', 3600, JSON.stringify(rows));
}

export async function findLiveStreamForGift(id) {
  const { rows } = await db.query(
    `SELECT id, creator_id, allow_gifts FROM live_streams WHERE id = $1 AND status = 'live'`,
    [id]
  );
  return rows[0] || null;
}

export async function findActiveGiftById(giftId) {
  const { rows } = await db.query(
    `SELECT id, name, emoji, coin_cost, creator_revenue_pct FROM virtual_gifts WHERE id = $1 AND is_active = TRUE`,
    [giftId]
  );
  return rows[0] || null;
}

export async function processGiftTransaction({ streamId, senderId, recipientId, giftId, quantity, totalCoins, creatorEarnings, systemMessage, systemMetadata }) {
  return db.transaction(async (client) => {
    const balance = await client.query(
      `SELECT balance FROM coin_balances WHERE user_id = $1 FOR UPDATE`,
      [senderId]
    );
    if (!balance.rows[0] || balance.rows[0].balance < totalCoins) {
      const err = new Error('Coins insuffisants');
      err.status = 402;
      err.code = 'INSUFFICIENT_COINS';
      throw err;
    }

    await client.query(`
      UPDATE coin_balances SET balance = balance - $1, total_spent = total_spent + $1, updated_at = NOW()
      WHERE user_id = $2
    `, [totalCoins, senderId]);

    const giftTx = await client.query(`
      INSERT INTO gift_transactions (stream_id, sender_id, recipient_id, gift_id, quantity, total_coins, creator_earnings)
      VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id
    `, [streamId, senderId, recipientId, giftId, quantity, totalCoins, creatorEarnings]);

    if (creatorEarnings > 0) {
      await creditPending(client, recipientId, creatorEarnings, {
        currency: 'XOF', entryType: 'live_gift', refType: 'gift', refId: giftTx.rows[0].id,
        idempotencyKey: `gift:${giftTx.rows[0].id}`, earned: true,
      });
    }

    await client.query(`
      UPDATE live_streams SET gifts_revenue = gifts_revenue + $1, total_revenue = total_revenue + $1
      WHERE id = $2
    `, [creatorEarnings, streamId]);

    // Enregistrer la part plateforme (50% de la valeur des cadeaux) dans platform_revenues
    const platformRevenueXof = totalCoins * Number(process.env.COIN_NET_VALUE_FCFA || 4) - creatorEarnings; // 1 coin = 10 FCFA
    if (platformRevenueXof > 0) {
      await client.query(
        `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
         VALUES ('live_gift_platform_share', $1, $2, 'XOF', $3)`,
        [streamId, platformRevenueXof, JSON.stringify({ senderId, recipientId, giftId, quantity, totalCoins })]
      );
    }

    // Si ce live participe à une Battle PK active, mettre à jour le score du duel
    const battleRes = await client.query(
      `SELECT id, host_stream_id, challenger_stream_id FROM live_battles
       WHERE (host_stream_id = $1 OR challenger_stream_id = $1)
         AND status = 'active' AND ends_at > NOW()
       LIMIT 1 FOR UPDATE`,
      [streamId]
    );
    if (battleRes.rows.length > 0) {
      const battle = battleRes.rows[0];
      const isHost = battle.host_stream_id === streamId;
      await client.query(
        `UPDATE live_battles
         SET host_points = host_points + $1,
             challenger_points = challenger_points + $2
         WHERE id = $3`,
        [isHost ? totalCoins : 0, !isHost ? totalCoins : 0, battle.id]
      );
    }

    await client.query(`
      INSERT INTO live_chat_messages (stream_id, user_id, content, type, metadata)
      VALUES ($1, $2, $3, 'gift', $4)
    `, [streamId, senderId, systemMessage, JSON.stringify(systemMetadata)]);
  });
}

// ── Comptage de viewers via Redis Set (idempotent, distinct, O(1)) ─────

export async function addViewer(streamId, userId) {
  const key = `live:viewers:set:${streamId}`;
  await redis.sadd(key, userId);
  await redis.expire(key, 4 * 3600); // auto-nettoyage si jamais un `leave` est manqué
  return redis.scard(key);
}

export async function removeViewer(streamId, userId) {
  const key = `live:viewers:set:${streamId}`;
  await redis.srem(key, userId);
  return redis.scard(key);
}

export async function countViewers(streamId) {
  return redis.scard(`live:viewers:set:${streamId}`);
}

export async function deleteViewersSet(streamId) {
  await redis.del(`live:viewers:set:${streamId}`);
}

export async function syncViewerCount(streamId, count) {
  await db.query(`
    UPDATE live_streams
    SET viewer_count = $1, peak_viewers = GREATEST(peak_viewers, $1)
    WHERE id = $2 AND status = 'live'
  `, [count, streamId]);
}

export async function incrementTotalViewers(streamId) {
  await db.query(`
    UPDATE live_streams SET total_viewers = total_viewers + 1 WHERE id = $1 AND status = 'live'
  `, [streamId]);
}

export async function createGift(data) {
  const { name, emoji, animationUrl, thumbnailUrl, animationType, coinCost, creatorRevenuePct, sortOrder } = data;
  const { rows } = await db.query(`
    INSERT INTO virtual_gifts (name, emoji, animation_url, thumbnail_url, animation_type, coin_cost, creator_revenue_pct, sort_order)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
    RETURNING *
  `, [
    name, emoji || null, animationUrl || null, thumbnailUrl || null,
    animationType || 'basic', coinCost, creatorRevenuePct ?? 70, sortOrder ?? 0,
  ]);
  return rows[0];
}

export async function updateGift(id, data) {
  const fields = [];
  const values = [];
  let idx = 1;

  const map = {
    name: 'name', emoji: 'emoji', animationUrl: 'animation_url', thumbnailUrl: 'thumbnail_url',
    animationType: 'animation_type', coinCost: 'coin_cost', creatorRevenuePct: 'creator_revenue_pct',
    sortOrder: 'sort_order', isActive: 'is_active',
  };

  for (const [key, column] of Object.entries(map)) {
    if (data[key] !== undefined) {
      fields.push(`${column} = $${idx++}`);
      values.push(data[key]);
    }
  }

  if (fields.length === 0) return findActiveGiftByIdAnyStatus(id);

  values.push(id);
  const { rows } = await db.query(
    `UPDATE virtual_gifts SET ${fields.join(', ')} WHERE id = $${idx} RETURNING *`,
    values
  );
  return rows[0] || null;
}

export async function findActiveGiftByIdAnyStatus(id) {
  const { rows } = await db.query(`SELECT * FROM virtual_gifts WHERE id = $1`, [id]);
  return rows[0] || null;
}
