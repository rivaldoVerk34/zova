export interface VisualSearchResult {
  id?: string;
  title: string;
  matchedSimilarity: number;
  originalPrice: number;
  zovaPrice: number;
  savingsPercent: number;
  imageUrl: string;
  sellerName: string;
  badgeVerified: boolean;
  categoryName?: string;
}

class VisualSearchService {
  private get apiBase(): string {
    // Configurable via VITE_API_URL en production
    const env = typeof import.meta !== 'undefined' ? (import.meta as any).env : {};
    return (env?.VITE_API_URL ?? 'http://localhost:3001') + '/api/v1';
  }

  public async analyzeImageAndSearch(imageName: string): Promise<VisualSearchResult[]> {
    try {
      const response = await fetch(`${this.apiBase}/commerce/visual-search`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          imageName,
          query: imageName,
          limit: 10,
        }),
      });

      if (!response.ok) {
        throw new Error(`HTTP ${response.status}: Impossible d'effectuer la recherche visuelle`);
      }

      const json = await response.json();
      return json.data || [];
    } catch (error) {
      console.warn('⚠️ Échec de la recherche visuelle réseau, repli sur données minimales:', error);
      return [];
    }
  }
}

export const visualSearchService = new VisualSearchService();
