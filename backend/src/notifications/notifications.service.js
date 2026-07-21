import * as notifRepo from './notifications.repository.js';
import { toNotificationDTO } from './notifications.mapper.js';

export async function listMyNotifications(userId, page, limit) {
  const offset = (page - 1) * limit;
  const [rows, unreadCount] = await Promise.all([
    notifRepo.findByRecipient(userId, limit, offset),
    notifRepo.countUnread(userId),
  ]);
  return {
    data: rows.map(toNotificationDTO),
    unreadCount,
    page,
    limit,
  };
}

export async function markAllAsRead(userId) {
  await notifRepo.markAllAsRead(userId);
}

export async function markOneAsRead(id, userId) {
  await notifRepo.markOneAsRead(id, userId);
}

export async function remove(id, userId) {
  await notifRepo.remove(id, userId);
}
