import * as liveRepo from './live.repository.js';
import { toLiveListItemDTO, toLiveDetailDTO } from './live.mapper.js';
import { AppError, NotFoundError, ForbiddenError } from '../core/errors/AppError.js';

export async function listActiveLives() {
  const cached = await liveRepo.findCachedActiveLives();
  if (cached) return { data: cached, cached: true };

  const rows = await liveRepo.findActiveLives();
  const lives = rows.map(toLiveListItemDTO);
  await liveRepo.cacheActiveLives(lives);

  return { data: lives, cached: false };
}

export async function startStream(user, { title, description, category, productId }) {
  const streamKey = `live_${user.id}_${Date.now()}`;
  const rtmpUrl = process.env.RTMP_URL || 'rtmp://localhost:1935/live';
  const hlsBase = process.env.HLS_BASE_URL || 'http://localhost:3001';

  await liveRepo.endActiveStreamsByCreator(user.id);

  const stream = await liveRepo.createStream(user.id, {
    title, description, streamKey, rtmpUrl,
    playbackUrl: `${hlsBase}/live/${user.id}/playlist.m3u8`,
    hlsUrl: `${hlsBase}/live/${user.id}/index.m3u8`,
    category, productId,
  });

  await liveRepo.invalidateActiveLivesCache();

  return stream;
}

export async function getLiveDetail(id) {
  const live = await liveRepo.findLiveById(id);
  if (!live) throw new NotFoundError('Live introuvable');
  return toLiveDetailDTO(live);
}

export async function endStream(id, userId) {
  const stream = await liveRepo.findStreamOwnedByUser(id, userId);
  if (!stream.found) throw new NotFoundError('Live introuvable');
  if (!stream.owned) throw new ForbiddenError('Non autorisé');

  const result = await liveRepo.endStream(id);
  await liveRepo.invalidateActiveLivesCache();
  await liveRepo.deleteViewersCache(id);

  return result;
}

// Vérifie qu'un rôle 'publisher' Agora demandé sur ce canal (stream_key) appartient
// bien à l'utilisateur — appelé avant toute délivrance de token de diffusion.
export async function verifyStreamOwnership(streamKey, userId) {
  return liveRepo.findLiveByStreamKeyOwnedByUser(streamKey, userId);
}

export async function sendChatMessage(streamId, user, message) {
  const stream = await liveRepo.findLiveStreamForChat(streamId);
  if (!stream) throw new NotFoundError('Live introuvable ou terminé');
  if (!stream.allow_chat) throw new ForbiddenError('Chat désactivé');

  const saved = await liveRepo.insertChatMessage(streamId, user.id, message);

  return {
    id: saved.id,
    user: user.username,
    avatar: user.avatar_url,
    text: saved.content,
    type: saved.type,
    time: saved.created_at,
  };
}

export async function getChatHistory(streamId) {
  return liveRepo.findChatHistory(streamId);
}

export async function listGifts() {
  const cached = await liveRepo.findCachedGifts();
  if (cached) return cached;

  const rows = await liveRepo.findActiveGifts();
  await liveRepo.cacheGifts(rows);
  return rows;
}

export async function sendGift(streamId, sender, { giftId, quantity }) {
  const stream = await liveRepo.findLiveStreamForGift(streamId);
  if (!stream) throw new NotFoundError('Live introuvable ou terminé');
  if (!stream.allow_gifts) throw new ForbiddenError('Cadeaux désactivés');

  const gift = await liveRepo.findActiveGiftById(giftId);
  if (!gift) throw new NotFoundError('Cadeau introuvable');

  const totalCoins = gift.coin_cost * quantity;
  const creatorEarnings = Math.floor((totalCoins * gift.creator_revenue_pct * Number(process.env.COIN_NET_VALUE_FCFA || 4)) / 100); // valeur nette par coin (provisoire)

  await liveRepo.processGiftTransaction({
    streamId,
    senderId: sender.id,
    recipientId: stream.creator_id,
    giftId,
    quantity,
    totalCoins,
    creatorEarnings,
    systemMessage: `a envoyé ${gift.emoji} ${gift.name} x${quantity}`,
    systemMetadata: { giftId, giftName: gift.name, emoji: gift.emoji, quantity, totalCoins },
  });

  return { gift, quantity, totalCoins };
}

// ── Viewers : Redis Set, idempotent, pas d'écriture DB à chaque lecture ──

export async function joinLive(streamId, user) {
  const count = await liveRepo.addViewer(streamId, user.id);
  await liveRepo.incrementTotalViewers(streamId);
  await liveRepo.syncViewerCount(streamId, count);
  await liveRepo.insertChatMessage(streamId, user.id, `${user.username} a rejoint le live`, 'join');
  return count;
}

export async function leaveLive(streamId, userId) {
  const count = await liveRepo.removeViewer(streamId, userId);
  await liveRepo.syncViewerCount(streamId, count);
  return count;
}

export async function getViewerCount(streamId) {
  // Lecture pure : aucune écriture DB ici, contrairement à l'ancien comportement.
  return liveRepo.countViewers(streamId);
}

export async function createGift(data) {
  if (!data.name || !data.coinCost || data.coinCost < 1) {
    throw new AppError('Nom et coût en coins (positif) requis', 400, 'INVALID_GIFT_DATA');
  }

  const gift = await liveRepo.createGift(data);
  await liveRepo.cacheGifts(await liveRepo.findActiveGifts()); // rafraîchit le cache immédiatement
  return gift;
}

export async function updateGift(id, data) {
  const existing = await liveRepo.findActiveGiftByIdAnyStatus(id);
  if (!existing) throw new NotFoundError('Cadeau introuvable');

  const updated = await liveRepo.updateGift(id, data);
  await liveRepo.cacheGifts(await liveRepo.findActiveGifts());
  return updated;
}
