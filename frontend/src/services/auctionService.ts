// ============================================================
// ZOVA Frontend — src/services/auctionService.ts
// Enchères réelles connectées à /api/v1/auctions (aucune donnée fictive).
// ============================================================

import { api } from './api';

export interface AuctionItem {
  id: string;
  title: string;
  description: string;
  currentBid: number;
  minBidIncrement: number;
  highestBidder: string;
  totalBids: number;
  endTime: number;
  imageUrl: string;
  category: string;
  sellerName: string;
  sellerAvatar: string;
  status: 'live' | 'ended';
}

export interface BidHistory {
  bidder: string;
  amount: number;
  timestamp: number;
}

class AuctionService {
  private auctions: AuctionItem[] = [];
  private bidHistories: Record<string, BidHistory[]> = {};
  private listeners: Array<() => void> = [];

  public getAuctions(): AuctionItem[] {
    return this.auctions;
  }

  public getAuctionById(id: string): AuctionItem | undefined {
    return this.auctions.find(a => a.id === id);
  }

  public getHistory(auctionId: string): BidHistory[] {
    return this.bidHistories[auctionId] || [];
  }

  public async fetchAuctions(): Promise<AuctionItem[]> {
    try {
      const res = await api.get<{ success?: boolean; data?: any[] }>('/api/v1/auctions');
      const rows = Array.isArray(res?.data) ? res.data : [];
      this.auctions = rows.map((a: any) => ({
        id: String(a.id),
        title: a.product_title ?? a.title ?? 'Enchère',
        description: a.description ?? '',
        currentBid: Number(a.current_price ?? a.starting_price ?? 0),
        minBidIncrement: Number(a.min_increment ?? 1),
        highestBidder: a.winner_username ?? a.highest_bidder ?? '—',
        totalBids: Number(a.bid_count ?? 0),
        endTime: a.ends_at ? new Date(a.ends_at).getTime() : Date.now(),
        imageUrl: Array.isArray(a.product_images) && a.product_images[0] ? String(a.product_images[0]) : '',
        category: a.category ?? 'Enchère Live',
        sellerName: a.seller_username ?? '',
        sellerAvatar: a.seller_avatar_url ?? '',
        status: a.ends_at && new Date(a.ends_at).getTime() <= Date.now() ? 'ended' : 'live',
      }));
      this.notify();
    } catch {
      // Hors-ligne ou serveur arrêté
    }
    return this.auctions;
  }

  public placeBid(auctionId: string, amount: number, bidderName: string): { success: boolean; message: string } {
    const auc = this.getAuctionById(auctionId);
    if (!auc) return { success: false, message: 'Enchère introuvable.' };
    if (auc.status === 'ended' || auc.endTime <= Date.now()) {
      return { success: false, message: 'Cette enchère est terminée !' };
    }
    if (amount < auc.currentBid + auc.minBidIncrement) {
      return { success: false, message: `Enchère minimum : ${auc.currentBid + auc.minBidIncrement}` };
    }

    auc.currentBid = amount;
    auc.highestBidder = bidderName;
    auc.totalBids += 1;
    if (!this.bidHistories[auctionId]) this.bidHistories[auctionId] = [];
    this.bidHistories[auctionId].unshift({ bidder: bidderName, amount, timestamp: Date.now() });
    this.notify();

    api.post(`/api/v1/auctions/${encodeURIComponent(auctionId)}/bid`, { amount }).catch(() => {/* */});
    return { success: true, message: 'Enchère envoyée.' };
  }

  public subscribe(fn: () => void): () => void {
    this.listeners.push(fn);
    return () => {
      this.listeners = this.listeners.filter(l => l !== fn);
    };
  }

  private notify(): void {
    this.listeners.forEach(fn => fn());
  }
}

export const auctionService = new AuctionService();
