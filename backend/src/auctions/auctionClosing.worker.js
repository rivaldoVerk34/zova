import * as auctionRepo from './auction.repository.js';

const CHECK_INTERVAL = 60 * 1000; // toutes les minutes

async function closeExpiredAuctions() {
  const auctions = await auctionRepo.findEndableAuctions();
  if (auctions.length === 0) return;

  let closedWithOrder = 0;
  let closedWithoutWinner = 0;

  for (const auction of auctions) {
    if (auction.winner_id) {
      const product = await auctionRepo.findProductForAuction(auction.product_id);
      await auctionRepo.closeAuctionWithOrder(auction, product);
      closedWithOrder++;
    } else {
      await auctionRepo.closeAuctionWithoutWinner(auction.id);
      closedWithoutWinner++;
    }
  }

  console.log(`🔨 Enchères clôturées : ${closedWithOrder} avec commande créée, ${closedWithoutWinner} sans enchérisseur`);
}

export function startAuctionClosingWorker() {
  closeExpiredAuctions().catch(err => console.error('❌ Clôture enchères initiale:', err));
  setInterval(() => {
    closeExpiredAuctions().catch(err => console.error('❌ Clôture enchères:', err));
  }, CHECK_INTERVAL);
}
