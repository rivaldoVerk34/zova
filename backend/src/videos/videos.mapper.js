export function toVideoCardDTO(v) {
  return {
    id: v.id,
    title: v.title,
    thumbnailUrl: v.thumbnail_url,
    videoUrl: v.video_url,
    hlsUrl: v.hls_url,
    viewsCount: Number(v.views_count) || 0,
    likesCount: Number(v.likes_count) || 0,
    durationMs: Number(v.duration_ms) || 0,
    hashtags: v.hashtags,
    publishedAt: v.published_at,
    creator: {
      id: v.creator_id,
      username: v.creator_username,
      displayName: v.creator_name,
      avatarUrl: v.creator_avatar,
      isVerified: v.creator_verified,
    },
  };
}

export function toVideoDetailDTO(v) {
  return {
    id: v.id,
    title: v.title,
    description: v.description,
    videoUrl: v.video_url,
    hlsUrl: v.hls_url,
    thumbnailUrl: v.thumbnail_url,
    durationMs: Number(v.duration_ms) || 0,
    viewsCount: Number(v.views_count) || 0,
    likesCount: Number(v.likes_count) || 0,
    commentsCount: Number(v.comments_count) || 0,
    sharesCount: Number(v.shares_count) || 0,
    hashtags: v.hashtags,
    status: v.status,
    visibility: v.visibility,
    createdAt: v.created_at,
    publishedAt: v.published_at,
    creator: {
      id: v.creator_id,
      username: v.creator_username,
      displayName: v.creator_name,
      avatarUrl: v.creator_avatar,
      isVerified: v.creator_verified,
      followersCount: Number(v.creator_followers) || 0,
    },
  };
}

export function toCommentDTO(c) {
  return {
    id: c.id,
    content: c.content,
    likesCount: Number(c.likes_count) || 0,
    createdAt: c.created_at,
    username: c.username,
    avatarUrl: c.avatar_url,
    isVerified: c.is_verified,
  };
}

export function toHashtagDTO(h) {
  return {
    name: h.name,
    videosCount: Number(h.videos_count) || 0,
    viewsCount: Number(h.views_count) || 0,
  };
}

export function toUploadResultDTO(video, cloudinaryResult) {
  return {
    videoId: video.id,
    videoUrl: cloudinaryResult.secure_url,
    thumbnailUrl: video.thumbnail_url,
    duration: cloudinaryResult.duration,
    cloudinaryId: cloudinaryResult.public_id,
    status: 'processing',
  };
}
