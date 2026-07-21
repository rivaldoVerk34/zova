export function toCharityListItemDTO(c) {
  return {
    id: c.id,
    name: c.name,
    category: c.category,
    isVerified: c.is_verified,
    totalRaised: Number(c.total_raised) || 0,
    donorCount: Number(c.donor_count) || 0,
    imageUrl: c.image_url,
  };
}

export function toCharityDetailDTO(charity, updates, topDonors) {
  return {
    id: charity.id,
    name: charity.name,
    description: charity.description,
    category: charity.category,
    isVerified: charity.is_verified,
    totalRaised: Number(charity.total_raised) || 0,
    donorCount: Number(charity.donor_count) || 0,
    imageUrl: charity.image_url,
    updates: updates.map(u => ({
      id: u.id,
      content: u.content,
      createdAt: u.created_at,
    })),
    topDonors: topDonors.map(d => ({
      username: d.is_anonymous ? null : d.username,
      amount: Number(d.amount) || 0,
      isAnonymous: d.is_anonymous,
      createdAt: d.created_at,
    })),
  };
}
