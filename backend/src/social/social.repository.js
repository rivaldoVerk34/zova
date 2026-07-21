import { db } from '../config/database.js';

export async function findUserById(userId) {
  const { rows } = await db.query(`SELECT id, username FROM users WHERE id = $1 AND status = 'active'`, [userId]);
  return rows[0] || null;
}

export async function insertFollow(followerId, followingId) {
  await db.query(
    `INSERT INTO follows (follower_id, following_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`,
    [followerId, followingId]
  );
}

export async function insertFollowNotification(recipientId, actorId, actorUsername) {
  await db.query(`
    INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
    VALUES ($1, $2, 'follow', $2, 'user', 'Nouveau abonné', $3)
  `, [recipientId, actorId, `@${actorUsername} te suit maintenant`]);
}

export async function deleteFollow(followerId, followingId) {
  await db.query(`DELETE FROM follows WHERE follower_id = $1 AND following_id = $2`, [followerId, followingId]);
}

export async function findFollowers(userId, limit, offset) {
  const { rows } = await db.query(`
    SELECT u.id, u.username, u.display_name, u.avatar_url, u.is_verified,
           p.followers_count, f.created_at as followed_at
    FROM follows f
    JOIN users u ON u.id = f.follower_id
    LEFT JOIN user_profiles p ON p.user_id = u.id
    WHERE f.following_id = $1
    ORDER BY f.created_at DESC
    LIMIT $2 OFFSET $3
  `, [userId, limit, offset]);
  return rows;
}

export async function findFollowing(userId, limit, offset) {
  const { rows } = await db.query(`
    SELECT u.id, u.username, u.display_name, u.avatar_url, u.is_verified, u.is_creator,
           p.followers_count, f.created_at as followed_at
    FROM follows f
    JOIN users u ON u.id = f.following_id
    LEFT JOIN user_profiles p ON p.user_id = u.id
    WHERE f.follower_id = $1 AND u.status = 'active'
    ORDER BY f.created_at DESC
    LIMIT $2 OFFSET $3
  `, [userId, limit, offset]);
  return rows;
}

export async function findIsFollowing(followerId, followingId) {
  const { rows } = await db.query(
    `SELECT follower_id FROM follows WHERE follower_id = $1 AND following_id = $2`,
    [followerId, followingId]
  );
  return rows.length > 0;
}

export async function findActiveVideo(videoId) {
  const { rows } = await db.query(`SELECT id, creator_id FROM videos WHERE id = $1 AND status = 'active'`, [videoId]);
  return rows[0] || null;
}

export async function insertLike(userId, videoId) {
  await db.query(`INSERT INTO likes (user_id, video_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`, [userId, videoId]);
}

export async function deleteLike(userId, videoId) {
  await db.query(`DELETE FROM likes WHERE user_id = $1 AND video_id = $2`, [userId, videoId]);
}

export async function findVideoLikesCount(videoId) {
  const { rows } = await db.query(`SELECT likes_count FROM videos WHERE id = $1`, [videoId]);
  return rows[0]?.likes_count || 0;
}

export async function insertLikeNotification(recipientId, actorId, videoId) {
  await db.query(`
    INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title)
    VALUES ($1, $2, 'like', $3, 'video', 'Nouveau like')
  `, [recipientId, actorId, videoId]);
}

export async function findComments(videoId, limit, offset) {
  const { rows } = await db.query(`
    SELECT c.id, c.content, c.likes_count, c.replies_count, c.is_pinned, c.created_at,
           u.id as user_id, u.username, u.display_name, u.avatar_url, u.is_verified
    FROM comments c
    JOIN users u ON u.id = c.user_id
    WHERE c.video_id = $1 AND c.parent_id IS NULL AND c.is_deleted = FALSE
    ORDER BY c.is_pinned DESC, c.likes_count DESC, c.created_at DESC
    LIMIT $2 OFFSET $3
  `, [videoId, limit, offset]);
  return rows;
}

export async function insertComment(videoId, userId, parentId, content) {
  const { rows } = await db.query(`
    INSERT INTO comments (video_id, user_id, parent_id, content)
    VALUES ($1, $2, $3, $4)
    RETURNING id, content, likes_count, replies_count, created_at
  `, [videoId, userId, parentId || null, content]);
  return rows[0];
}

export async function incrementVideoComments(videoId) {
  await db.query(`UPDATE videos SET comments_count = comments_count + 1 WHERE id = $1`, [videoId]);
}

export async function incrementParentReplies(parentId) {
  await db.query(`UPDATE comments SET replies_count = replies_count + 1 WHERE id = $1`, [parentId]);
}

export async function insertCommentNotification(recipientId, actorId, videoId, contentPreview) {
  await db.query(`
    INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
    VALUES ($1, $2, 'comment', $3, 'video', 'Nouveau commentaire', $4)
  `, [recipientId, actorId, videoId, contentPreview]);
}

export async function findCommentById(commentId) {
  const { rows } = await db.query(`SELECT user_id, video_id FROM comments WHERE id = $1`, [commentId]);
  return rows[0] || null;
}

export async function softDeleteComment(commentId) {
  await db.query(`UPDATE comments SET is_deleted = TRUE, deleted_at = NOW() WHERE id = $1`, [commentId]);
}

export async function decrementVideoComments(videoId) {
  await db.query(`UPDATE videos SET comments_count = GREATEST(0, comments_count - 1) WHERE id = $1`, [videoId]);
}

export async function insertBlock(blockerId, blockedId) {
  await db.query(`INSERT INTO blocks (blocker_id, blocked_id) VALUES ($1,$2) ON CONFLICT DO NOTHING`, [blockerId, blockedId]);
}

export async function deleteFollowsBetween(userA, userB) {
  await db.query(
    `DELETE FROM follows WHERE (follower_id=$1 AND following_id=$2) OR (follower_id=$2 AND following_id=$1)`,
    [userA, userB]
  );
}

export async function deleteBlock(blockerId, blockedId) {
  await db.query(`DELETE FROM blocks WHERE blocker_id = $1 AND blocked_id = $2`, [blockerId, blockedId]);
}

export async function findBlockedUsers(blockerId) {
  const { rows } = await db.query(`
    SELECT u.id, u.username, u.display_name, u.avatar_url, b.created_at as blocked_at
    FROM blocks b
    JOIN users u ON u.id = b.blocked_id
    WHERE b.blocker_id = $1
    ORDER BY b.created_at DESC
  `, [blockerId]);
  return rows;
}
