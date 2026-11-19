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
    const { auction, previousWinnerId, extended } =
      await auctionRepo.placeBidTransactional(auctionId, bidder.id, bidder.username, amount);

    // Notifie l'ancien meilleur enchérisseur qu'il vient d'être dépassé — sans bloquer
    // la réponse si l'insertion échoue pour une raison quelconque (non bloquant).
    if (previousWinnerId && previousWinnerId !== bidder.id) {
      auctionRepo.notifyOutbid(previousWinnerId, bidder.username, auctionId, amount)
        .catch(err => console.error('Notification surenchère échouée:', err.message));
    }

    return {
      currentPrice: parseFloat(amount),
      bidCount: Number(auction.bid_count),
      endsAt: auction.ends_at,
      extended,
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

  const price = Number(startingPrice);
  const increment = Number(minIncrement);
  const duration = Number(durationMinutes);

  if (!Number.isFinite(price) || price <= 0) {
    throw new ValidationError('Prix de départ invalide : doit être un nombre positif');
  }
  if (!Number.isFinite(increment) || increment <= 0) {
    throw new ValidationError('Incrément minimum invalide : doit être un nombre strictement positif');
  }
  // Bornes de durée : 5 minutes minimum (évite une enchère qui se termine avant que
  // quiconque ne la voie), 7 jours maximum (évite un inventaire bloqué indéfiniment).
  if (!Number.isFinite(duration) || duration < 5 || duration > 10080) {
    throw new ValidationError('Durée invalide : entre 5 minutes et 7 jours (10080 min)');
  }

  const product = await auctionRepo.findOwnedProduct(productId, sellerId);
  if (!product) throw new NotFoundError('Produit introuvable');

  const auction = await auctionRepo.create({
    sellerId, productId,
    title: `🔥 Enchère — ${product.title}`,
    startingPrice, minIncrement, durationMinutes,
  });

  return toAuctionListItemDTO({ ...auction, product_title: product.title, seller_username: null, bid_count: 0 });
}
