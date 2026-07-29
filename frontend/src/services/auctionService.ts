export interface AuctionItem {
  id: string;
  title: string;
  description: string;
  currentBid: number;
  minBidIncrement: number;
  highestBidder: string;
  totalBids: number;
  endTime: number; // timestamp ms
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
  private auctions: AuctionItem[] = [
    {
      id: 'auc-1',
      title: 'Sneakers Off-White Limited Edition #042',
      description: 'Édition collector rare signée avec certificat d\'authenticité NFT.',
      currentBid: 420,
      minBidIncrement: 10,
      highestBidder: 'Alexandre_Paris',
      totalBids: 28,
      endTime: Date.now() + 1000 * 60 * 15 + 45 * 1000, // +15min 45s
      imageUrl: 'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=800&auto=format&fit=crop&q=80',
      category: 'Streetwear & Collector',
      sellerName: 'SneakerVault Studio',
      sellerAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80',
      status: 'live'
    },
    {
      id: 'auc-2',
      title: 'Montre Chronographe Automatique Titanium',
      description: 'Boîtier titane grade 5, mouvement suisse automatique 72h réserve de marche.',
      currentBid: 1250,
      minBidIncrement: 50,
      highestBidder: 'Sophie_Geneve',
      totalBids: 41,
      endTime: Date.now() + 1000 * 60 * 42 + 10 * 1000, // +42min 10s
      imageUrl: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800&auto=format&fit=crop&q=80',
      category: 'Horlogerie Luxe',
      sellerName: 'Timepiece Heritage',
      sellerAvatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80',
      status: 'live'
    },
    {
      id: 'auc-3',
      title: 'Appareil Photo Mirrorless 8K + Objectif 50mm f/1.2',
      description: 'Kit pro prêt pour le cinéma et le live streaming haut de gamme.',
      currentBid: 2890,
      minBidIncrement: 100,
      highestBidder: 'Lucas_Studio',
      totalBids: 64,
      endTime: Date.now() + 1000 * 60 * 4 + 18 * 1000, // +4min 18s (Fin imminente !)
      imageUrl: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=800&auto=format&fit=crop&q=80',
      category: 'Tech & Photo',
      sellerName: 'ProCamera Tech',
      sellerAvatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80',
      status: 'live'
    }
  ];

  private bidHistories: Record<string, BidHistory[]> = {
    'auc-1': [
      { bidder: 'Alexandre_Paris', amount: 420, timestamp: Date.now() - 1000 * 45 },
      { bidder: 'Claire_M', amount: 410, timestamp: Date.now() - 1000 * 120 },
      { bidder: 'Marc_K', amount: 390, timestamp: Date.now() - 1000 * 300 }
    ],
    'auc-2': [
      { bidder: 'Sophie_Geneve', amount: 1250, timestamp: Date.now() - 1000 * 90 },
      { bidder: 'Jean_Luxe', amount: 1200, timestamp: Date.now() - 1000 * 240 }
    ],
    'auc-3': [
      { bidder: 'Lucas_Studio', amount: 2890, timestamp: Date.now() - 1000 * 30 },
      { bidder: 'VideoMaker_99', amount: 2790, timestamp: Date.now() - 1000 * 180 }
    ]
  };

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

  public placeBid(auctionId: string, amount: number, bidderName: string): { success: boolean; message: string } {
    const auc = this.getAuctionById(auctionId);
    if (!auc) return { success: false, message: 'Enchère introuvable.' };
    if (auc.status === 'ended' || auc.endTime <= Date.now()) {
      return { success: false, message: 'Cette enchère est terminée !' };
    }

    if (amount <= auc.currentBid) {
      return { success: false, message: `L'enchère doit être supérieure à ${auc.currentBid} €` };
    }

    auc.currentBid = amount;
    auc.highestBidder = bidderName;
    auc.totalBids += 1;

    // Anti-Sniping Protocol: If bid within last 30s, extend timer by 30s
    const timeLeft = auc.endTime - Date.now();
    if (timeLeft < 30 * 1000) {
      auc.endTime += 30 * 1000;
    }

    if (!this.bidHistories[auctionId]) {
      this.bidHistories[auctionId] = [];
    }
    this.bidHistories[auctionId].unshift({
      bidder: bidderName,
      amount: amount,
      timestamp: Date.now()
    });

    this.notify();
    return { success: true, message: `Surenchère de ${amount} € validée avec succès !` };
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
