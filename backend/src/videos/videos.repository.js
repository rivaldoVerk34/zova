import { db } from '../config/database.js';
import { redis } from '../config/redis.js';

export async function createProcessingVideo(userId, videoId, data) {
  const { originalName, secureUrl, eagerUrl, thumbnailUrl, durationMs } = data;
  const { rows } = await db.query(`
    INSERT INTO videos
      (creator_id, title, video_url, hls_url, thumbnail_url, duration_ms, status, visibility)
    VALUES ($1, $2, $3, $4, $5, $6, 'processing', 'public')
    RETURNING id, title, video_url, thumbnail_url, status, created_at
  `, [
    userId,
    originalName.replace(/\.[^/.]+$/, '') || 'Ma vidéo',
    secureUrl, eagerUrl, thumbnailUrl, durationMs,
  ]);
  return rows[0];
}

export async function publishVideo(videoId, userId, data) {
  const { title, description, visibility, durationMs, hashtags, allowComments, allowDuet, musicTrackId } = data;
  const { rows } = await db.query(`
    UPDATE videos SET
      title = $1, description = $2, visibility = $3,
      duration_ms = COALESCE($4, duration_ms), hashtags = $5,
      allow_comments = $6, allow_duet = $7, status = 'active',
      music_track_id = $8,
      published_at = NOW(), updated_at = NOW()
    WHERE id = $9 AND creator_id = $10
    RETURNING id, title, visibility, status, published_at, video_url, thumbnail_url, music_track_id
  `, [title, description || null, visibility, durationMs || null, hashtags,
      allowComments !== false, allowDuet !== false, musicTrackId || null, videoId, userId]);
  return rows[0] || null;
}

export async function findActiveMusicTrack(trackId) {
  const { rows } = await db.query(
    `SELECT id FROM music_tracks WHERE id = $1 AND is_active = TRUE`, [trackId]
  );
  return rows[0] || null;
}

export async function incrementMusicTrackUsage(trackId) {
  await db.query(`UPDATE music_tracks SET usage_count = usage_count + 1 WHERE id = $1`, [trackId]);
}

export async function upsertHashtag(tag) {
  await db.query(`
    INSERT INTO hashtags (name, videos_count) VALUES ($1, 1)
    ON CONFLICT (name) DO UPDATE SET videos_count = hashtags.videos_count + 1
  `, [tag]);
  const { rows } = await db.query(`SELECT id FROM hashtags WHERE name = $1`, [tag]);
  return rows[0] || null;
}

export async function linkVideoHashtag(videoId, hashtagId) {
  await db.query(
    `INSERT INTO video_hashtags (video_id, hashtag_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`,
    [videoId, hashtagId]
  );
}

export async function incrementCreatorVideoCount(userId) {
  await db.query(`UPDATE user_profiles SET videos_count = videos_count + 1 WHERE user_id = $1`, [userId]);
}

export async function invalidateTrendingCache() {
  await redis.del('videos:trending');
}

// ── FEED (déjà corrigé : scoring Redis précalculé, requêtes paramétrées) ──

export async function findCachedFeed(cacheKey) {
  const cached = await redis.get(cacheKey);
  return cached ? JSON.parse(cached) : null;
}

export async function cacheFeed(cacheKey, data) {
  await redis.setex(cacheKey, 30, JSON.stringify(data));
}

export async function findRankedCandidates(offset, limit) {
  const raw = await redis.zrevrange('videos:ranked:global', offset, offset + limit * 3 - 1, 'WITHSCORES');
  const baseScores = new Map();
  for (let i = 0; i < raw.length; i += 2) baseScores.set(raw[i], parseFloat(raw[i + 1]));
  return baseScores;
}

export async function findFollowingIds(userId) {
  const { rows } = await db.query(`SELECT following_id FROM follows WHERE follower_id = $1`, [userId]);
  return new Set(rows.map(r => r.following_id));
}

export async function findRecentlyWatchedIds(userId) {
  const { rows } = await db.query(
    `SELECT video_id FROM watch_history WHERE user_id = $1 AND watched_at > NOW() - INTERVAL '24 hours'`,
    [userId]
  );
  return new Set(rows.map(w => w.video_id));
}

export async function hydrateFeedVideos(ids, excludeCreatorId) {
  const { rows } = await db.query(`
    SELECT
      v.id, v.title, v.description, v.video_url, v.hls_url, v.thumbnail_url,
      v.duration_ms, v.views_count::int, v.likes_count::int, v.comments_count::int,
      v.shares_count::int, v.hashtags, v.has_products, v.published_at,
      u.id AS creator_id, u.username AS creator_username, u.display_name AS creator_name,
      u.avatar_url AS creator_avatar, u.is_verified AS creator_verified,
      CASE WHEN v.has_products THEN (
        SELECT json_agg(json_build_object(
          'id', vp.id, 'product_id', vp.product_id, 'timestamp_ms', vp.timestamp_ms,
          'position_x', vp.position_x, 'position_y', vp.position_y,
          'title', p.title, 'base_price', p.base_price,
          'currency_code', p.currency_code, 'image', (p.images->0->>'url')
        ))
        FROM video_products vp
        JOIN products p ON p.id = vp.product_id
        WHERE vp.video_id = v.id AND p.is_active = TRUE AND p.deleted_at IS NULL
      ) END AS products
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    WHERE v.id = ANY($1::uuid[]) AND v.creator_id != $2
  `, [ids, excludeCreatorId]);
  return rows;
}

// ── Trending / Explore / Détail / Vues / Suppression ──

export async function findCachedTrending(page, limit) {
  const cached = await redis.get(`videos:trending:${page}:${limit}`);
  return cached ? JSON.parse(cached) : null;
}

export async function cacheTrending(page, limit, rows) {
  await redis.setex(`videos:trending:${page}:${limit}`, 300, JSON.stringify(rows));
}

export async function findTrending(limit = 20, offset = 0) {
  const { rows } = await db.query(`
    SELECT
      v.id, v.title, v.thumbnail_url, v.video_url, v.hls_url,
      v.views_count::int, v.likes_count::int, v.duration_ms::int,
      v.hashtags, v.published_at,
      u.id AS creator_id, u.username AS creator_username, u.display_name AS creator_name,
      u.avatar_url AS creator_avatar, u.is_verified AS creator_verified
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    WHERE v.status = 'active' AND v.visibility = 'public' AND u.status = 'active'
    ORDER BY (v.likes_count * 2 + v.views_count + v.shares_count * 3) DESC
    LIMIT $1 OFFSET $2
  `, [limit, offset]);
  return rows;
}

export async function findExplore({ hashtag, search, limit, offset }) {
  const { rows } = await db.query(`
    SELECT
      v.id, v.title, v.thumbnail_url, v.video_url, v.hls_url,
      v.views_count::int, v.likes_count::int, v.duration_ms::int,
      v.hashtags, v.published_at,
      u.id AS creator_id, u.username AS creator_username, u.display_name AS creator_name,
      u.avatar_url AS creator_avatar, u.is_verified AS creator_verified
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    WHERE v.status = 'active' AND v.visibility = 'public' AND u.status = 'active'
      AND ($1::text IS NULL OR $1 = ANY(v.hashtags))
      AND ($2::text IS NULL OR to_tsvector('french', v.title || ' ' || COALESCE(v.description,'')) @@ plainto_tsquery('french', $2))
    ORDER BY v.views_count DESC, v.published_at DESC
    LIMIT $3 OFFSET $4
  `, [hashtag, search, limit, offset]);
  return rows;
}

export async function findVideoById(id) {
  const { rows } = await db.query(`
    SELECT v.*, u.username AS creator_username, u.display_name AS creator_name,
           u.avatar_url AS creator_avatar, u.is_verified AS creator_verified,
           p.followers_count AS creator_followers
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    LEFT JOIN user_profiles p ON p.user_id = v.creator_id
    WHERE v.id = $1 AND v.deleted_at IS NULL AND v.status = 'active'
  `, [id]);
  return rows[0] || null;
}

export async function incrementViews(id) {
  await db.query(`UPDATE videos SET views_count = views_count + 1 WHERE id = $1`, [id]);
}

export async function insertWatchHistory(userId, videoId, watchPct, watchMs, source) {
  await db.query(`
    INSERT INTO watch_history (user_id, video_id, watch_pct, watch_ms, source)
    VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING
  `, [userId, videoId, watchPct || 0, watchMs || 0, source || 'feed']);
}

export async function findVideoOwnedByUser(id) {
  const { rows } = await db.query(`SELECT id, creator_id FROM videos WHERE id = $1`, [id]);
  return rows[0] || null;
}

export async function softDeleteVideo(id) {
  await db.query(`UPDATE videos SET deleted_at = NOW(), status = 'deleted' WHERE id = $1`, [id]);
}

export async function decrementCreatorVideoCount(userId) {
  await db.query(`UPDATE user_profiles SET videos_count = GREATEST(0, videos_count - 1) WHERE user_id = $1`, [userId]);
}

export async function findCachedTrendingHashtags() {
  const cached = await redis.get('hashtags:trending');
  return cached ? JSON.parse(cached) : null;
}

export async function cacheTrendingHashtags(rows) {
  await redis.setex('hashtags:trending', 600, JSON.stringify(rows));
}

export async function findTrendingHashtags() {
  const { rows } = await db.query(`
    SELECT name, videos_count, views_count FROM hashtags
    ORDER BY videos_count DESC LIMIT 20
  `);
  return rows;
}

export async function findActiveUserByUsername(username) {
  const { rows } = await db.query(
    `SELECT id FROM users WHERE LOWER(username) = LOWER($1) AND status = 'active'`,
    [username]
  );
  return rows[0] || null;
}

export async function findVideosByCreator(creatorId, limit, offset) {
  const { rows } = await db.query(`
    SELECT v.id, v.title, v.thumbnail_url, v.video_url, v.hls_url,
           v.views_count, v.likes_count, v.duration_ms, v.published_at,
           u.id AS creator_id, u.username AS creator_username, u.display_name AS creator_name,
           u.avatar_url AS creator_avatar, u.is_verified AS creator_verified
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    WHERE v.creator_id = $1 AND v.status = 'active' AND v.visibility = 'public' AND v.deleted_at IS NULL
    ORDER BY v.published_at DESC LIMIT $2 OFFSET $3
  `, [creatorId, limit, offset]);
  return rows;
}


export async function findVideoComments(videoId) {
  const { rows } = await db.query(`
    SELECT c.id, c.content, c.likes_count, c.created_at,
           u.username, u.avatar_url, u.is_verified
    FROM comments c
    JOIN users u ON u.id = c.user_id
    WHERE c.video_id = $1 AND c.is_deleted = FALSE AND c.parent_id IS NULL
    ORDER BY c.created_at DESC LIMIT 50
  `, [videoId]);
  return rows;
}

export async function insertVideoComment(videoId, userId, content) {
  const { rows } = await db.query(`
    INSERT INTO comments (video_id, user_id, content)
    VALUES ($1, $2, $3)
    RETURNING id, content, created_at
  `, [videoId, userId, content]);
  return rows[0];
}

export async function incrementVideoComments(videoId) {
  await db.query(`UPDATE videos SET comments_count = comments_count + 1 WHERE id = $1`, [videoId]);
}

export async function findCachedMusicLibrary() {
  const cached = await redis.get('music:library');
  return cached ? JSON.parse(cached) : null;
}

export async function cacheMusicLibrary(rows) {
  await redis.setex('music:library', 600, JSON.stringify(rows));
}

export async function findMusicLibrary(limit = 50) {
  const { rows } = await db.query(`
    SELECT id, title, artist, url, cover_url, duration_ms, category, usage_count
    FROM music_tracks
    WHERE is_active = TRUE
    ORDER BY usage_count DESC, created_at DESC
    LIMIT $1
  `, [limit]);
  return rows;
}

// Masque les vidéos des comptes bloqués, dans les deux sens.
export async function withoutBlocked(userId, videos) {
  const { rows } = await db.query(
    `SELECT CASE WHEN blocker_id = $1 THEN blocked_id ELSE blocker_id END AS id
     FROM blocks WHERE blocker_id = $1 OR blocked_id = $1`, [userId]);
  const hidden = new Set(rows.map((r) => r.id));
  return videos.filter((v) => !hidden.has(v.creator_id ?? v.creator?.id));
}
