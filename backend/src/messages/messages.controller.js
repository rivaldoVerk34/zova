import fs from 'fs/promises';
import os from 'os';
import path from 'path';
import crypto from 'crypto';
import * as messagesService from './messages.service.js';
import { ok } from '../core/http/respond.js';
import { VideoProcessor } from '../videos/video.processor.js';
import { uploadAudioToCloudinary } from '../videos/cloudinary.gateway.js';

export async function listConversations(req, res, next) {
  try {
    ok(res, await messagesService.listMyConversations(req.user.id));
  } catch (err) { next(err); }
}

export async function listMessages(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 50);
    const result = await messagesService.listMessages(req.params.conversationId, req.user.id, page, limit);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function sendMessage(req, res, next) {
  try {
    const { recipientId, content } = req.body;
    const result = await messagesService.sendMessage(
      { id: req.user.id, username: req.user.username },
      recipientId,
      content
    );

    const io = req.app.get('io');
    if (io) {
      io.to(`conv:${result.conversationId}`).emit('new_message', {
        ...result.message,
        conversationId: result.conversationId,
      });
      io.to(`user:${result.recipientId}`).emit('new_conversation', { conversationId: result.conversationId });
    }

    res.status(201).json({
      success: true,
      data: { message: result.message, conversationId: result.conversationId },
    });
  } catch (err) { next(err); }
}

export async function sendVoiceMessage(req, res, next) {
  const id = crypto.randomUUID();
  const rawPath = path.join(os.tmpdir(), `zova_voice_in_${id}`);
  const outPath = path.join(os.tmpdir(), `zova_voice_out_${id}.m4a`);
  try {
    if (!req.file?.buffer) {
      return res.status(400).json({ success: false, error: 'Fichier audio requis' });
    }
    const { recipientId, durationMs, waveform } = req.body;
    await fs.writeFile(rawPath, req.file.buffer);
    await VideoProcessor.normalizeVoiceNote(rawPath, outPath);
    const compressedBuffer = await fs.readFile(outPath);
    const uploaded = await uploadAudioToCloudinary(compressedBuffer, `voice_${req.user.id}_${id}`);

    let parsedWaveform = [];
    if (typeof waveform === 'string') {
      try { parsedWaveform = JSON.parse(waveform); } catch {}
    } else if (Array.isArray(waveform)) {
      parsedWaveform = waveform;
    }

    const result = await messagesService.sendVoiceMessage(
      { id: req.user.id, username: req.user.username },
      recipientId,
      {
        voiceNoteUrl: uploaded.secure_url,
        durationMs: Number(durationMs) || 0,
        waveform: parsedWaveform,
      }
    );

    const io = req.app.get('io');
    if (io) {
      io.to(`conv:${result.conversationId}`).emit('new_message', {
        ...result.message,
        conversationId: result.conversationId,
      });
      io.to(`user:${result.recipientId}`).emit('new_conversation', { conversationId: result.conversationId });
    }

    res.status(201).json({
      success: true,
      data: { message: result.message, conversationId: result.conversationId },
    });
  } catch (err) {
    next(err);
  } finally {
    await fs.unlink(rawPath).catch(() => {});
    await fs.unlink(outPath).catch(() => {});
  }
}

export async function deleteMessage(req, res, next) {
  try {
    await messagesService.deleteMessage(req.params.id, req.user.id);
    res.json({ success: true });
  } catch (err) { next(err); }
}
