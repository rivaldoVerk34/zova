export function toFollowUserDTO(u) {
  return {
    id: u.id,
    username: u.username,
    displayName: u.display_name,
    avatarUrl: u.avatar_url,
    isVerified: u.is_verified,
    isCreator: u.is_creator,
    followersCount: Number(u.followers_count) || 0,
    followedAt: u.followed_at,
  };
}

export function toCommentDTO(c) {
  return {
    id: c.id,
    content: c.content,
    likesCount: Number(c.likes_count) || 0,
    repliesCount: Number(c.replies_count) || 0,
    isPinned: c.is_pinned,
    createdAt: c.created_at,
    user: {
      id: c.user_id,
      username: c.username,
      displayName: c.display_name,
      avatarUrl: c.avatar_url,
      isVerified: c.is_verified,
    },
  };
}

export function toBlockedUserDTO(u) {
  return {
    id: u.id,
    username: u.username,
    displayName: u.display_name,
    avatarUrl: u.avatar_url,
    blockedAt: u.blocked_at,
  };
}
