import * as liveService from './live.service.js';
import { ok } from '../core/http/respond.js';

export async function ping(req, res) {
  res.json({ module: 'live', status: 'ok' });
}

export async function list(req, res, next) {
  try {
    const { data, cached } = await liveService.listActiveLives();
    res.json({ success: true, data, cached });
  } catch (err) { next(err); }
}

export async function start(req, res, next) {
  try {
    const stream = await liveService.startStream(
      { id: req.user.id, username: req.user.username, avatar_url: req.user.avatar_url },
      req.body
    );

    const io = req.app.get('io');
    if (io) {
      io.emit('live:started', {
        streamId: stream.id,
        creator: req.user.username,
        creatorAvatar: req.user.avatar_url,
        title: req.body.title,
        category: req.body.category,
      });
    }

    res.status(201).json({ success: true, data: stream });
  } catch (err) { next(err); }
}

export async function getDetail(req, res, next) {
  try {
    ok(res, await liveService.getLiveDetail(req.params.id));
  } catch (err) { next(err); }
}

export async function end(req, res, next) {
  try {
    const result = await liveService.endStream(req.params.id, req.user.id);

    const io = req.app.get('io');
    if (io) io.to(`live:${req.params.id}`).emit('live:ended', { streamId: req.params.id });

    ok(res, result);
  } catch (err) { next(err); }
}

export async function getAgoraToken(req, res, next) {
  try {
    const { RtcTokenBuilder, RtcRole } = await import('agora-token');
    const { channel, uid = 0, role = 'publisher' } = req.query;
    if (!channel) return res.status(400).json({ success: false, error: { message: 'channel requis' } });

    // Un rôle 'publisher' donne le droit de diffuser sur ce canal Agora : on vérifie
    // que l'utilisateur est bien le créateur du live correspondant AVANT de délivrer
    // le token, pour empêcher qu'un tiers détourne la diffusion d'un autre live.
    if (role === 'publisher') {
      const ownership = await liveService.verifyStreamOwnership(channel, req.user.id);
      if (!ownership.found) {
        return res.status(404).json({ success: false, error: { message: 'Live introuvable ou terminé', code: 'LIVE_NOT_FOUND' } });
      }
      if (!ownership.owned) {
        return res.status(403).json({ success: false, error: { message: 'Non autorisé à diffuser sur ce canal', code: 'NOT_STREAM_OWNER' } });
      }
    }

    const appId = process.env.AGORA_APP_ID;
    const appCert = process.env.AGORA_APP_CERTIFICATE;
    const expireTime = 3600;
    const currentTime = Math.floor(Date.now() / 1000);
    const privilegeExpire = currentTime + expireTime;

    const agoraRole = role === 'publisher' ? RtcRole.PUBLISHER : RtcRole.SUBSCRIBER;
    const token = RtcTokenBuilder.buildTokenWithUid(
      appId, appCert, channel, parseInt(uid), agoraRole, privilegeExpire, privilegeExpire
    );

    res.json({ success: true, data: { token, appId, channel, uid: parseInt(uid), expireTime } });
  } catch (err) { next(err); }
}

export async function sendChat(req, res, next) {
  try {
    const msg = await liveService.sendChatMessage(
      req.params.id,
      { id: req.user.id, username: req.user.username, avatar_url: req.user.avatar_url },
      req.body.message.trim()
    );

    const io = req.app.get('io');
    if (io) io.to(`live:${req.params.id}`).emit('live:chat', msg);

    ok(res, msg);
  } catch (err) { next(err); }
}

export async function getChatHistory(req, res, next) {
  try {
    ok(res, await liveService.getChatHistory(req.params.id));
  } catch (err) { next(err); }
}

export async function listGifts(req, res, next) {
  try {
    ok(res, await liveService.listGifts());
  } catch (err) { next(err); }
}

export async function sendGift(req, res, next) {
  try {
    const { gift, quantity, totalCoins } = await liveService.sendGift(
      req.params.id,
      { id: req.user.id, username: req.user.username, avatar_url: req.user.avatar_url },
      req.body
    );

    const io = req.app.get('io');
    if (io) {
      io.to(`live:${req.params.id}`).emit('live:gift', {
        sender: req.user.username,
        avatar: req.user.avatar_url,
        gift,
        quantity,
        totalCoins,
      });
    }

    res.json({ success: true, data: { message: 'Cadeau envoyé', totalCoins } });
  } catch (err) {
    if (err.status) return res.status(err.status).json({ success: false, error: { message: err.message, code: err.code } });
    next(err);
  }
}

export async function getViewers(req, res, next) {
  try {
    const count = await liveService.getViewerCount(req.params.id);
    ok(res, { viewers: count });
  } catch (err) { next(err); }
}

export async function join(req, res, next) {
  try {
    const count = await liveService.joinLive(req.params.id, {
      id: req.user.id, username: req.user.username, avatar_url: req.user.avatar_url,
    });

    const io = req.app.get('io');
    if (io) {
      io.to(`live:${req.params.id}`).emit('live:join', {
        user: req.user.username,
        avatar: req.user.avatar_url,
        viewers: count,
      });
    }

    ok(res, { viewers: count });
  } catch (err) { next(err); }
}

export async function leave(req, res, next) {
  try {
    const count = await liveService.leaveLive(req.params.id, req.user.id);

    const io = req.app.get('io');
    if (io) io.to(`live:${req.params.id}`).emit('live:leave', { viewers: count });

    ok(res, { viewers: count });
  } catch (err) { next(err); }
}

export async function createGift(req, res, next) {
  try {
    if (req.user.role !== 'admin') {
      return res.status(403).json({ success: false, error: { message: 'Réservé aux administrateurs', code: 'ADMIN_ONLY' } });
    }
    const gift = await liveService.createGift(req.body);
    res.status(201).json({ success: true, data: gift });
  } catch (err) { next(err); }
}

export async function updateGift(req, res, next) {
  try {
    if (req.user.role !== 'admin') {
      return res.status(403).json({ success: false, error: { message: 'Réservé aux administrateurs', code: 'ADMIN_ONLY' } });
    }
    const gift = await liveService.updateGift(req.params.giftId, req.body);
    res.json({ success: true, data: gift });
  } catch (err) { next(err); }
}
