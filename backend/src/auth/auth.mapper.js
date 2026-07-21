export function toAuthUserDTO(user) {
  return {
    id: user.id,
    username: user.username,
    email: user.email,
    role: user.role || 'user',
  };
}

export function toMeDTO(row) {
  return {
    id: row.id,
    username: row.username,
    email: row.email,
    phoneNumber: row.phone_number,
    displayName: row.display_name,
    avatarUrl: row.avatar_url,
    bio: row.bio,
    role: row.role,
    status: row.status,
    isVerified: row.is_verified,
    isCreator: row.is_creator,
    countryCode: row.country_code,
    createdAt: row.created_at,
    stats: {
      followers: Number(row.followers_count) || 0,
      following: Number(row.following_count) || 0,
      videos: Number(row.videos_count) || 0,
      totalLikes: Number(row.total_likes) || 0,
    },
  };
}

export function toSessionDTO(s) {
  return {
    id: s.id,
    deviceName: s.device_name,
    deviceType: s.device_type,
    ipAddress: s.ip_address,
    lastUsedAt: s.last_used_at,
    createdAt: s.created_at,
  };
}
