import * as socialService from './social.service.js';
import * as notifService from '../notifications/notifications.service.js';
import { ok } from '../core/http/respond.js';

export async function follow(req, res, next) {
  try {
    const result = await socialService.followUser(req.user.id, req.user.username, req.params.userId);
    res.json({ success: true, message: `Tu suis maintenant @${result.username}` });
  } catch (err) { next(err); }
}

export async function unfollow(req, res, next) {
  try {
    await socialService.unfollowUser(req.user.id, req.params.userId);
    res.json({ success: true, message: 'Abonnement annulé' });
  } catch (err) { next(err); }
}

export async function listFollowers(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 20);
    const data  = await socialService.listFollowers(req.params.userId, page, limit);
    res.json({ success: true, data, page, limit });
  } catch (err) { next(err); }
}

export async function listFollowing(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 20);
    const data  = await socialService.listFollowing(req.params.userId, page, limit);
    res.json({ success: true, data, page, limit });
  } catch (err) { next(err); }
}

export async function isFollowing(req, res, next) {
  try {
    const isFollowing = await socialService.isFollowing(req.user.id, req.params.userId);
    ok(res, { isFollowing });
  } catch (err) { next(err); }
}

export async function like(req, res, next) {
  try {
    const data = await socialService.likeVideo(req.user.id, req.params.videoId);
    res.json({ success: true, data: { likes_count: data.likesCount } });
  } catch (err) { next(err); }
}

export async function unlike(req, res, next) {
  try {
    const data = await socialService.unlikeVideo(req.user.id, req.params.videoId);
    res.json({ success: true, data: { likes_count: data.likesCount } });
  } catch (err) { next(err); }
}

export async function listComments(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 20);
    const data  = await socialService.listComments(req.params.videoId, page, limit);
    res.json({ success: true, data, page, limit });
  } catch (err) { next(err); }
}

export async function createComment(req, res, next) {
  try {
    const { content, parentId } = req.body;
    const data = await socialService.createComment(
      req.params.videoId,
      { id: req.user.id, username: req.user.username },
      parentId,
      content
    );
    res.status(201).json({ success: true, data });
  } catch (err) { next(err); }
}

export async function deleteComment(req, res, next) {
  try {
    await socialService.deleteComment(req.params.commentId, req.user.id);
    res.json({ success: true, message: 'Commentaire supprimé' });
  } catch (err) { next(err); }
}

// Délègue au module notifications déjà refactorisé — pas de logique dupliquée
export async function listNotifications(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 20);
    const result = await notifService.listMyNotifications(req.user.id, page, limit);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function markAllNotificationsRead(req, res, next) {
  try {
    await notifService.markAllAsRead(req.user.id);
    res.json({ success: true, message: 'Toutes les notifications marquées comme lues' });
  } catch (err) { next(err); }
}

export async function block(req, res, next) {
  try {
    await socialService.blockUser(req.user.id, req.params.userId);
    res.json({ success: true, message: 'Utilisateur bloqué' });
  } catch (err) { next(err); }
}

export async function unblock(req, res, next) {
  try {
    await socialService.unblockUser(req.user.id, req.params.userId);
    res.json({ success: true, message: 'Utilisateur débloqué' });
  } catch (err) { next(err); }
}

export async function listBlocks(req, res, next) {
  try {
    ok(res, await socialService.listBlockedUsers(req.user.id));
  } catch (err) { next(err); }
}
