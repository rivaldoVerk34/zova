export function toAuctionListItemDTO(a) {
  return {
    id: a.id,
    title: a.title,
    status: a.status,
    productTitle: a.product_title,
    productImages: a.product_images,
    sellerUsername: a.seller_username,
    startingPrice: Number(a.starting_price) || 0,
    currentPrice: Number(a.current_price) || 0,
    minIncrement: Number(a.min_increment) || 0,
    bidCount: Number(a.bid_count) || 0,
    winnerUsername: a.winner_username,
    endsAt: a.ends_at,
  };
}

export function toAuctionDetailDTO(a, bids) {
  return {
    id: a.id,
    title: a.title,
    status: a.status,
    productTitle: a.product_title,
    productImages: a.product_images,
    sellerUsername: a.seller_username,
    startingPrice: Number(a.starting_price) || 0,
    currentPrice: Number(a.current_price) || 0,
    minIncrement: Number(a.min_increment) || 0,
    bidCount: Number(a.bid_count) || 0,
    winnerUsername: a.winner_username,
    endsAt: a.ends_at,
    bids: bids.map(b => ({
      id: b.id,
      bidderUsername: b.bidder_username,
      amount: Number(b.amount) || 0,
      createdAt: b.created_at,
    })),
  };
}
