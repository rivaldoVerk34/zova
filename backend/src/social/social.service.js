import * as socialRepo from './social.repository.js';
import { toFollowUserDTO, toCommentDTO, toBlockedUserDTO } from './social.mapper.js';
import { NotFoundError, ValidationError, ForbiddenError } from '../core/errors/AppError.js';

export async function followUser(followerId, followerUsername, targetId) {
  if (targetId === followerId) throw new ValidationError('Tu ne peux pas te suivre toi-même');

  const target = await socialRepo.findUserById(targetId);
  if (!target) throw new NotFoundError('Utilisateur introuvable');

  await socialRepo.insertFollow(followerId, targetId);
  await socialRepo.insertFollowNotification(targetId, followerId, followerUsername);

  return { username: target.username };
}

export async function unfollowUser(followerId, targetId) {
  await socialRepo.deleteFollow(followerId, targetId);
}

export async function listFollowers(userId, page, limit) {
  const offset = (page - 1) * limit;
  const rows = await socialRepo.findFollowers(userId, limit, offset);
  return rows.map(toFollowUserDTO);
}

export async function listFollowing(userId, page, limit) {
  const offset = (page - 1) * limit;
  const rows = await socialRepo.findFollowing(userId, limit, offset);
  return rows.map(toFollowUserDTO);
}

export async function isFollowing(followerId, targetId) {
  return socialRepo.findIsFollowing(followerId, targetId);
}

export async function likeVideo(userId, videoId) {
  const video = await socialRepo.findActiveVideo(videoId);
  if (!video) throw new NotFoundError('Vidéo introuvable');

  await socialRepo.insertLike(userId, videoId);
  const likesCount = await socialRepo.findVideoLikesCount(videoId);

  if (video.creator_id !== userId) {
    await socialRepo.insertLikeNotification(video.creator_id, userId, videoId);
  }

  return { likesCount: Number(likesCount) };
}

export async function unlikeVideo(userId, videoId) {
  await socialRepo.deleteLike(userId, videoId);
  const likesCount = await socialRepo.findVideoLikesCount(videoId);
  return { likesCount: Number(likesCount) };
}

export async function listComments(videoId, page, limit) {
  const offset = (page - 1) * limit;
  const rows = await socialRepo.findComments(videoId, limit, offset);
  return rows.map(toCommentDTO);
}

export async function createComment(videoId, user, parentId, content) {
  const video = await socialRepo.findActiveVideo(videoId);
  if (!video) throw new NotFoundError('Vidéo introuvable');

  const comment = await socialRepo.insertComment(videoId, user.id, parentId, content);
  await socialRepo.incrementVideoComments(videoId);

  if (parentId) await socialRepo.incrementParentReplies(parentId);

  if (video.creator_id !== user.id) {
    await socialRepo.insertCommentNotification(video.creator_id, user.id, videoId, content.slice(0, 100));
  }

  return comment;
}

export async function deleteComment(commentId, userId) {
  const comment = await socialRepo.findCommentById(commentId);
  if (!comment) throw new NotFoundError('Commentaire introuvable');
  if (comment.user_id !== userId) throw new ForbiddenError('Non autorisé');

  await socialRepo.softDeleteComment(commentId);
  await socialRepo.decrementVideoComments(comment.video_id);
}

export async function blockUser(blockerId, targetId) {
  if (targetId === blockerId) throw new ValidationError('Action invalide');
  await socialRepo.insertBlock(blockerId, targetId);
  await socialRepo.deleteFollowsBetween(blockerId, targetId);
}

export async function unblockUser(blockerId, targetId) {
  await socialRepo.deleteBlock(blockerId, targetId);
}

export async function listBlockedUsers(blockerId) {
  const rows = await socialRepo.findBlockedUsers(blockerId);
  return rows.map(toBlockedUserDTO);
}
