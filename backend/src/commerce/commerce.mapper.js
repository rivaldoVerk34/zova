export function toCategoryDTO(c) {
  return {
    id: c.id,
    name: c.name,
    slug: c.slug,
    iconUrl: c.icon_url,
    parentId: c.parent_id,
    sortOrder: c.sort_order,
  };
}

export function toProductListItemDTO(p) {
  return {
    id: p.id,
    title: p.title,
    slug: p.slug,
    images: p.images,
    basePrice: Number(p.base_price) || 0,
    comparePrice: p.compare_price ? Number(p.compare_price) : null,
    currencyCode: p.currency_code,
    averageRating: Number(p.average_rating) || 0,
    reviewCount: Number(p.review_count) || 0,
    totalSold: Number(p.total_sold) || 0,
    isDigital: p.is_digital,
    createdAt: p.created_at,
    seller: {
      username: p.seller_username,
      displayName: p.seller_name,
      avatarUrl: p.seller_avatar,
      isVerified: p.seller_verified,
    },
    category: p.category_name ? { name: p.category_name, slug: p.category_slug } : null,
    variants: (p.variants || []).map(toVariantDTO),
  };
}

export function toProductDetailDTO(p) {
  return {
    id: p.id,
    title: p.title,
    slug: p.slug,
    description: p.description,
    images: p.images,
    basePrice: Number(p.base_price) || 0,
    comparePrice: p.compare_price ? Number(p.compare_price) : null,
    currencyCode: p.currency_code,
    averageRating: Number(p.average_rating) || 0,
    reviewCount: Number(p.review_count) || 0,
    totalSold: Number(p.total_sold) || 0,
    viewsCount: Number(p.views_count) || 0,
    isDigital: p.is_digital,
    tags: p.tags,
    createdAt: p.created_at,
    seller: {
      username: p.seller_username,
      displayName: p.seller_name,
      avatarUrl: p.seller_avatar,
      isVerified: p.seller_verified,
    },
    categoryName: p.category_name,
    variants: (p.variants || []).map(toVariantDTO),
    reviews: (p.reviews || []).map(r => ({
      id: r.id,
      rating: r.rating,
      title: r.title,
      body: r.body,
      createdAt: r.created_at,
      user: r.user,
    })),
  };
}

export function toVariantDTO(v) {
  return {
    id: v.id,
    sku: v.sku,
    attributes: v.attributes,
    price: Number(v.price) || 0,
    stock: Number(v.stock) ?? v.stock_quantity,
    imageUrl: v.image_url,
  };
}
