export interface AmbassadorTier {
  name: string;
  badge: string;
  commissionPct: number;
  minSalesRequired: number;
  color: string;
}

class AmbassadorService {
  private tiers: AmbassadorTier[] = [
    { name: 'Bronze', badge: '🥉', commissionPct: 5, minSalesRequired: 0, color: '#cd7f32' },
    { name: 'Argent', badge: '🥈', commissionPct: 8, minSalesRequired: 10, color: '#c0c0c0' },
    { name: 'Or', badge: '🥇', commissionPct: 12, minSalesRequired: 50, color: '#ffd700' },
    { name: 'Diamant', badge: '💎', commissionPct: 15, minSalesRequired: 200, color: '#38bdf8' }
  ];

  public getCurrentStatus(currentSales: number = 24) {
    let currentTier = this.tiers[0];
    let nextTier = this.tiers[1];

    for (let i = this.tiers.length - 1; i >= 0; i--) {
      if (currentSales >= this.tiers[i].minSalesRequired) {
        currentTier = this.tiers[i];
        nextTier = this.tiers[i + 1] || this.tiers[i];
        break;
      }
    }

    const salesNeeded = Math.max(0, nextTier.minSalesRequired - currentSales);
    const progressPercent = nextTier.minSalesRequired === currentTier.minSalesRequired
      ? 100
      : Math.min(100, Math.round(((currentSales - currentTier.minSalesRequired) / (nextTier.minSalesRequired - currentTier.minSalesRequired)) * 100));

    return {
      currentSales,
      currentTier,
      nextTier,
      salesNeeded,
      progressPercent
    };
  }

  public getPredictiveInsights() {
    return [
      {
        title: '⚡ Créneau de Vente Optimal',
        description: 'L\'IA indique que 68% de vos abonnés achètent le Vendredi entre 18h et 21h.'
      },
      {
        title: '🔥 Alerte Rupture de Stock Prédictive',
        description: 'Le produit "Casque Studio ANC" sera en rupture dans 48h selon les tendances actuelles.'
      }
    ];
  }
}

export const ambassadorService = new AmbassadorService();
