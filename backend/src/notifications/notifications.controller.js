import * as notifService from './notifications.service.js';

export async function list(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 20);
    const result = await notifService.listMyNotifications(req.user.id, page, limit);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function markAllAsRead(req, res, next) {
  try {
    await notifService.markAllAsRead(req.user.id);
    res.json({ success: true, message: 'Toutes les notifications marquées comme lues' });
  } catch (err) { next(err); }
}

export async function markOneAsRead(req, res, next) {
  try {
    await notifService.markOneAsRead(req.params.id, req.user.id);
    res.json({ success: true });
  } catch (err) { next(err); }
}

export async function remove(req, res, next) {
  try {
    await notifService.remove(req.params.id, req.user.id);
    res.json({ success: true });
  } catch (err) { next(err); }
}
