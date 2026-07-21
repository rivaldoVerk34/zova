export function toNotificationDTO(n) {
  return {
    id: n.id,
    type: n.type,
    title: n.title,
    body: n.body,
    isRead: n.is_read,
    createdAt: n.created_at,
    readAt: n.read_at,
    actor: n.actor_username ? {
      username: n.actor_username,
      avatarUrl: n.actor_avatar,
      isVerified: n.actor_verified,
    } : null,
  };
}
