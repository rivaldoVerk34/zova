import * as assistantService from './assistant.service.js';
import { ok } from '../core/http/respond.js';

export async function sendMessage(req, res, next) {
  try {
    const data = await assistantService.sendMessage(
      { id: req.user.id, username: req.user.username },
      req.body.message
    );
    ok(res, data);
  } catch (err) { next(err); }
}

export async function streamMessage(req, res, next) {
  // Format de sortie : un objet JSON par ligne (ndjson), pas du SSE brut —
  // plus simple à consommer côté Flutter/Dio, qui n'a pas de support natif EventSource.
  res.setHeader('Content-Type', 'application/x-ndjson; charset=utf-8');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('X-Accel-Buffering', 'no'); // évite la mise en buffer par un proxy (nginx) devant le serveur

  try {
    const result = await assistantService.sendMessageStream(
      { id: req.user.id, username: req.user.username },
      req.body.message,
      (delta) => {
        res.write(JSON.stringify({ delta }) + '\n');
      }
    );
    res.write(JSON.stringify({ done: true, ...result }) + '\n');
    res.end();
  } catch (err) {
    // La réponse a peut-être déjà commencé (headers envoyés) : on ne peut plus faire next(err)
    // proprement dans ce cas, on écrit une ligne d'erreur explicite pour le client.
    res.write(JSON.stringify({ error: true, message: 'Erreur lors de la génération de la réponse' }) + '\n');
    res.end();
  }
}

export async function getConversationId(req, res, next) {
  try {
    ok(res, await assistantService.getConversationId(req.user.id));
  } catch (err) { next(err); }
}

export async function getSmartReplies(req, res, next) {
  try {
    const data = await assistantService.getSmartReplies(
      { id: req.user.id, username: req.user.username },
      req.body.lastMessage
    );
    ok(res, data);
  } catch (err) { next(err); }
}
