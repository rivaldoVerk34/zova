export function toGroupOrderListItemDTO(go) {
  return {
    id: go.id,
    title: go.title,
    status: go.status,
    productTitle: go.product_title,
    productImages: go.product_images,
    basePrice: Number(go.base_price) || 0,
    organizerUsername: go.organizer_username,
    targetMembers: Number(go.target_members) || 0,
    currentMembers: Number(go.current_members) || 0,
    paidMembers: Number(go.paid_members) || 0,
    amountPerMember: Number(go.amount_per_member) || 0,
    amountCollected: Number(go.amount_collected) || 0,
    expiresAt: go.expires_at,
    createdAt: go.created_at,
  };
}

export function toGroupOrderDetailDTO(go, members) {
  return {
    id: go.id,
    title: go.title,
    status: go.status,
    productTitle: go.product_title,
    productImages: go.product_images,
    organizerUsername: go.organizer_username,
    targetMembers: Number(go.target_members) || 0,
    currentMembers: Number(go.current_members) || 0,
    amountPerMember: Number(go.amount_per_member) || 0,
    amountCollected: Number(go.amount_collected) || 0,
    totalAmount: Number(go.total_amount) || 0,
    expiresAt: go.expires_at,
    createdAt: go.created_at,
    members: members.map(m => ({
      id: m.id,
      username: m.username,
      amount: Number(m.amount) || 0,
      status: m.status,
      paidAt: m.paid_at,
      createdAt: m.created_at,
    })),
  };
}
