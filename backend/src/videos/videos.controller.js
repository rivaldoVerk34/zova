import { withoutBlocked } from './videos.repository.js';
import * as videosService from './videos.service.js';
import { rewardWatchCoins } from './watchReward.service.js';
import { ok, created } from '../core/http/respond.js';

export async function rewardWatch(req, res, next) {
  try {
    const { watchPct } = req.body;
    const result = await rewardWatchCoins(req.user.id, req.params.id, parseFloat(watchPct || 100));
    res.json({ success: true, data: result });
  } catch (err) { next(err); }
}

export async function upload(req, res, next) {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, error: { message: 'Aucune vidéo fournie', code: 'NO_FILE' } });
    }
    const data = await videosService.uploadVideo(req.user.id, req.file.originalname, req.file.buffer);
    res.json({ success: true, data, message: 'Vidéo uploadée avec succès' });
  } catch (err) { next(err); }
}

export async function publish(req, res, next) {
  try {
    const video = await videosService.publishVideo(req.params.id, req.user.id, req.body);
    ok(res, video);
  } catch (err) { next(err); }
}

export async function getFeed(req, res, next) {
  try {
    const page = parseInt(req.query.page || 1);
    const limit = Math.min(parseInt(req.query.limit || 10), 20);
    const result = await videosService.getFeed(req.user.id, page, limit);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function listTrending(req, res, next) {
  try {
    const page = parseInt(req.query.page || 1);
    const limit = Math.min(parseInt(req.query.limit || 20), 20);
    ok(res, await hideBlocked(req, await videosService.listTrending(page, limit)));
  } catch (err) { next(err); }
}

export async function listExplore(req, res, next) {
  try {
    const result = await hideBlocked(req, await videosService.listExplore(req.query));
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function getDetail(req, res, next) {
  try {
    ok(res, await videosService.getVideoDetail(req.params.id));
  } catch (err) { next(err); }
}

export async function recordView(req, res, next) {
  try {
    await videosService.recordView(req.user.id, req.params.id, req.body);
    res.json({ success: true });
  } catch (err) { next(err); }
}

export async function remove(req, res, next) {
  try {
    await videosService.deleteVideo(req.params.id, req.user.id);
    res.json({ success: true, message: 'Vidéo supprimée' });
  } catch (err) { next(err); }
}

export async function listTrendingHashtags(req, res, next) {
  try {
    ok(res, await videosService.listTrendingHashtags());
  } catch (err) { next(err); }
}

export async function listByUsername(req, res, next) {
  try {
    const page = parseInt(req.query.page || 1);
    const limit = Math.min(parseInt(req.query.limit || 12), 30);
    const data = await videosService.listVideosByUsername(req.params.username, page, limit);
    res.json({ success: true, data, page, limit });
  } catch (err) { next(err); }
}

export async function listComments(req, res, next) {
  try {
    ok(res, await videosService.listComments(req.params.id));
  } catch (err) { next(err); }
}

export async function createComment(req, res, next) {
  try {
    const comment = await videosService.createComment(
      req.params.id,
      { id: req.user.id, username: req.user.username },
      req.body.content
    );
    ok(res, comment);
  } catch (err) { next(err); }
}

export async function listMusicLibrary(req, res, next) {
  try {
    ok(res, await videosService.listMusicLibrary());
  } catch (err) { next(err); }
}

async function hideBlocked(req, result) {
  if (!req.user) return result;
  if (Array.isArray(result)) return withoutBlocked(req.user.id, result);
  if (!Array.isArray(result?.data)) throw new Error('Format de liste inattendu');
  return { ...result, data: await withoutBlocked(req.user.id, result.data) };
}
