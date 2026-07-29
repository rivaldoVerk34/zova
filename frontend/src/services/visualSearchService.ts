export interface VisualSearchResult {
  title: string;
  matchedSimilarity: number;
  originalPrice: number;
  zovaPrice: number;
  savingsPercent: number;
  imageUrl: string;
  sellerName: string;
  badgeVerified: boolean;
}

class VisualSearchService {
  public async analyzeImageAndSearch(_imageName: string): Promise<VisualSearchResult[]> {
    // Simulate AI Feature Extraction & Vector Similarity Lookup
    await new Promise(resolve => setTimeout(resolve, 1200));

    return [
      {
        title: 'Casque ANC Studio Pro V3 (Équivalent Similaire)',
        matchedSimilarity: 98.4,
        originalPrice: 249.00,
        zovaPrice: 169.00,
        savingsPercent: 32,
        imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&auto=format&fit=crop&q=80',
        sellerName: 'TechStore Direct (Vérifié 📹)',
        badgeVerified: true
      },
      {
        title: 'Montre Chronographe Titane Édition Limitée',
        matchedSimilarity: 94.1,
        originalPrice: 1450.00,
        zovaPrice: 1100.00,
        savingsPercent: 24,
        imageUrl: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=400&auto=format&fit=crop&q=80',
        sellerName: 'Horlogerie Luxe Afrique',
        badgeVerified: true
      }
    ];
  }
}

export const visualSearchService = new VisualSearchService();
