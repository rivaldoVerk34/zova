import * as auctionRepo from './auction.repository.js';
import { toAuctionListItemDTO, toAuctionDetailDTO } from './auction.mapper.js';
import { NotFoundError, ValidationError } from '../core/errors/AppError.js';

export async function listActive() {
  const rows = await auctionRepo.findActive();
  return rows.map(toAuctionListItemDTO);
}

export async function getDetail(id) {
  const auction = await auctionRepo.findById(id);
  if (!auction) throw new NotFoundError('Enchère introuvable');
  const bids = await auctionRepo.findBids(id);
  return toAuctionDetailDTO(auction, bids);
}

export async function placeBid(auctionId, bidder, amount) {
  try {
    const updated = await auctionRepo.placeBidTransactional(auctionId, bidder.id, bidder.username, amount);
    return {
      currentPrice: parseFloat(amount),
      bidCount: Number(updated.bid_count),
    };
  } catch (err) {
    if (err.code === 'AUCTION_ENDED' || err.code === 'BID_TOO_LOW' || err.code === 'OWN_AUCTION') {
      throw new ValidationError(err.message);
    }
    throw err;
  }
}


export async function create(sellerId, data) {
  const { productId, startingPrice, minIncrement = 1, durationMinutes = 60 } = data;
  const product = await auctionRepo.findOwnedProduct(productId, sellerId);
  if (!product) throw new NotFoundError('Produit introuvable');

  const auction = await auctionRepo.create({
    sellerId, productId,
    title: `🔥 Enchère — ${product.title}`,
    startingPrice, minIncrement, durationMinutes,
  });

  return toAuctionListItemDTO({ ...auction, product_title: product.title, seller_username: null, bid_count: 0 });
}
