export function toLiveListItemDTO(row) {
  return {
    id: row.id,
    creator: row.creator,
    creatorName: row.creator_name,
    creatorAvatar: row.creator_avatar,
    creatorId: row.creator_id,
    verified: row.verified,
    title: row.title,
    description: row.description,
    thumbnail: row.thumbnail_url,
    playbackUrl: row.playback_url,
    hlsUrl: row.hls_url,
    viewers: Number(row.viewer_count) || 0,
    peakViewers: Number(row.peak_viewers) || 0,
    category: row.category,
    allowChat: row.allow_chat,
    allowGifts: row.allow_gifts,
    startedAt: row.started_at,
    product: row.product_name ? {
      id: row.pinned_product_id,
      name: row.product_name,
      price: parseFloat(row.product_price),
      stock: row.product_stock ?? 0,
    } : null,
  };
}

export function toLiveDetailDTO(live) {
  return {
    ...live,
    viewerCount: Number(live.viewer_count) || 0,
    peakViewers: Number(live.peak_viewers) || 0,
    totalViewers: Number(live.total_viewers) || 0,
    product: live.product_name ? {
      id: live.pinned_product_id,
      name: live.product_name,
      price: parseFloat(live.product_price),
      stock: live.product_stock ?? 0,
    } : null,
  };
}
