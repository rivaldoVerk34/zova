import * as videosRepo from './videos.repository.js';
import { recordWatch } from './watchView.js';
import { uploadVideoToCloudinary } from './cloudinary.gateway.js';
import {
  toVideoCardDTO,
  toVideoDetailDTO,
  toCommentDTO,
  toHashtagDTO,
  toUploadResultDTO,
} from './videos.mapper.js';
import { NotFoundError, ForbiddenError, ValidationError } from '../core/errors/AppError.js';

export async function uploadVideo(userId, originalName, buffer) {
  if (!buffer) throw new ValidationError('Aucune vidéo fournie');

  const videoId = `video_${userId}_${Date.now()}`;
  const result = await uploadVideoToCloudinary(buffer, userId, videoId);

  const video = await videosRepo.createProcessingVideo(userId, videoId, {
    originalName,
    secureUrl: result.secure_url,
    eagerUrl: result.eager?.[0]?.secure_url || result.secure_url,
    thumbnailUrl: result.secure_url.replace('/upload/', '/upload/so_0/').replace(/\.[^/.]+$/, '.jpg'),
    durationMs: Math.round((result.duration || 0) * 1000),
  });

  return {
    ...toUploadResultDTO(video, result),
    videoId: video.id,
    thumbnailUrl: video.thumbnail_url,
  };
}

export async function publishVideo(videoId, userId, data) {
  const tags = (data.hashtags || [])
    .map(t => t.toLowerCase().replace(/[^a-z0-9_]/g, '').substring(0, 50))
    .filter(Boolean);

  // Si une piste musicale est fournie, on vérifie qu'elle existe et est active
  // AVANT d'écrire — évite une vidéo publiée avec une référence morte/désactivée.
  if (data.musicTrackId) {
    const track = await videosRepo.findActiveMusicTrack(data.musicTrackId);
    if (!track) throw new NotFoundError('Piste musicale introuvable ou inactive');
  }

  const video = await videosRepo.publishVideo(videoId, userId, { ...data, hashtags: tags });
  if (!video) throw new NotFoundError('Vidéo introuvable');

  for (const tag of tags) {
    const hashtag = await videosRepo.upsertHashtag(tag);
    if (hashtag) await videosRepo.linkVideoHashtag(videoId, hashtag.id);
  }

  if (data.musicTrackId) {
    await videosRepo.incrementMusicTrackUsage(data.musicTrackId);
  }

  await videosRepo.incrementCreatorVideoCount(userId);
  await videosRepo.invalidateTrendingCache();

  return video;
}

const FEED_PAGE_SIZE = 20;

export async function getFeed(userId, page, limit) {
  const result = await buildFeed(userId, page, limit);
  return { ...result, data: await videosRepo.withoutBlocked(userId, result.data) };
}

async function buildFeed(userId, page, limit = FEED_PAGE_SIZE) {
  const offset = (page - 1) * limit;
  const cacheKey = `feed:${userId}:${page}:${limit}`;

  const cached = await videosRepo.findCachedFeed(cacheKey);
  if (cached) return { data: cached, cached: true, page, limit };

  const baseScores = await videosRepo.findRankedCandidates(offset, limit);
  const candidateIds = [...baseScores.keys()];
  if (candidateIds.length === 0) return { data: [], cached: false, page, limit };

  const [followingSet, watchedSet] = await Promise.all([
    videosRepo.findFollowingIds(userId),
    videosRepo.findRecentlyWatchedIds(userId),
  ]);

  const filteredIds = candidateIds.filter(id => !watchedSet.has(id));
  if (filteredIds.length === 0) return { data: [], cached: false, page, limit };

  const rows = await videosRepo.hydrateFeedVideos(filteredIds, userId);

  const boosted = rows
    .map(v => ({
      ...v,
      _finalScore: (baseScores.get(v.id) || 0)
        + (followingSet.has(v.creator_id) ? 25 : 0)
        + Math.random() * 5,
    }))
    .sort((a, b) => b._finalScore - a._finalScore)
    .slice(0, limit)
    .map(({ _finalScore, ...v }) => v);

  // Injection native d'une vidéo sponsorisée (ZOVA Promote) en 2ème position
  if (page === 1) {
    try {
      const { getActivePromotedVideoIds } = await import('./promote.service.js');
      const promoted = await getActivePromotedVideoIds(1);
      if (promoted.length > 0) {
        const promo = promoted[0];
        const [promotedRow] = await videosRepo.hydrateFeedVideos([promo.video_id], userId);
        if (promotedRow && !boosted.some(v => v.id === promotedRow.id)) {
          promotedRow.is_promoted = true;
          promotedRow.promotion_id = promo.id;
          boosted.splice(1, 0, promotedRow);
        }
      }
    } catch (_) {}
  }

  await videosRepo.cacheFeed(cacheKey, boosted);

  return { data: boosted, cached: false, page, limit };
}

export async function listTrending(page = 1, limit = 20) {
  const safeLimit = Math.min(limit, 20);
  const offset = (page - 1) * safeLimit;

  const cached = await videosRepo.findCachedTrending(page, safeLimit);
  if (cached) return cached.map(toVideoCardDTO);

  const rows = await videosRepo.findTrending(safeLimit, offset);
  await videosRepo.cacheTrending(page, safeLimit, rows);
  return rows.map(toVideoCardDTO);
}

export async function listExplore(query) {
  const page = parseInt(query.page || 1);
  const limit = Math.min(parseInt(query.limit || 20), 50);
  const offset = (page - 1) * limit;

  const rows = await videosRepo.findExplore({
    hashtag: query.hashtag || null,
    search: query.search || null,
    limit, offset,
  });

  return { data: rows.map(toVideoCardDTO), page, limit };
}

export async function getVideoDetail(id) {
  const video = await videosRepo.findVideoById(id);
  if (!video) throw new NotFoundError('Vidéo introuvable');

  return toVideoDetailDTO(video);
}

export async function recordView(userId, videoId, { watchPct, watchMs, source }) {
  await recordWatch(userId, videoId, watchPct, watchMs, source);
}

export async function deleteVideo(id, userId) {
  const video = await videosRepo.findVideoOwnedByUser(id);
  if (!video) throw new NotFoundError('Vidéo introuvable');
  if (video.creator_id !== userId) throw new ForbiddenError('Non autorisé');

  await videosRepo.softDeleteVideo(id);
  await videosRepo.decrementCreatorVideoCount(userId);
}

export async function listTrendingHashtags() {
  const cached = await videosRepo.findCachedTrendingHashtags();
  if (cached) return cached.map(toHashtagDTO);

  const rows = await videosRepo.findTrendingHashtags();
  await videosRepo.cacheTrendingHashtags(rows);
  return rows.map(toHashtagDTO);
}

export async function listVideosByUsername(username, page, limit) {
  const user = await videosRepo.findActiveUserByUsername(username);
  if (!user) throw new NotFoundError('Créateur introuvable');

  const offset = (page - 1) * limit;
  const rows = await videosRepo.findVideosByCreator(user.id, limit, offset);
  return rows.map(toVideoCardDTO);
}

export async function listComments(videoId) {
  const rows = await videosRepo.findVideoComments(videoId);
  return rows.map(toCommentDTO);
}

export async function createComment(videoId, user, content) {
  const comment = await videosRepo.insertVideoComment(videoId, user.id, content);
  await videosRepo.incrementVideoComments(videoId);
  return { ...comment, username: user.username };
}

export async function listMusicLibrary() {
  const cached = await videosRepo.findCachedMusicLibrary();
  if (cached) return cached;

  const rows = await videosRepo.findMusicLibrary();
  await videosRepo.cacheMusicLibrary(rows);
  return rows;
}
