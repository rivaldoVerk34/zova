// ============================================================
// ZOVA Frontend — src/services/donationService.ts
// Campagnes humanitaires réelles connectées à /api/v1/charities (zéro donnée fictive).
// ============================================================

import { CharityCampaign } from '../types';
import { api } from './api';
import { walletService } from './walletService';

class DonationService {
  private campaigns: CharityCampaign[] = [];

  public getCampaigns(): CharityCampaign[] {
    return this.campaigns;
  }

  public async fetchCampaigns(): Promise<CharityCampaign[]> {
    try {
      const res = await api.get<{ success?: boolean; data?: any[] }>('/api/v1/charities');
      const rows = Array.isArray(res?.data) ? res.data : [];
      this.campaigns = rows.map((c: any) => ({
        id: String(c.id),
        title: c.name ?? c.title ?? '',
        organization: c.organization ?? c.country ?? '',
        targetAmount: Number(c.goal_amount ?? 0),
        raisedAmount: Number(c.raised_amount ?? 0),
        donorsCount: Number(c.donors_count ?? 0),
        category: c.category ?? 'Impact',
        imageUrl: c.logo_url ?? c.image_url ?? '',
        description: c.description ?? '',
      }));
    } catch {
      // Hors-ligne ou serveur arrêté
    }
    return this.campaigns;
  }

  public makeDonation(campaignId: string, amount: number): { success: boolean; error?: string } {
    const campaign = this.campaigns.find(c => c.id === campaignId);
    if (!campaign) return { success: false, error: 'Campagne introuvable.' };

    const deducted = walletService.deduct(amount, `Don pour ${campaign.title}`, 'donation', campaign.organization);
    if (!deducted) {
      return { success: false, error: 'Solde insuffisant dans votre portefeuille pour effectuer ce don.' };
    }

    campaign.raisedAmount += amount;
    campaign.donorsCount += 1;
    api.post(`/api/v1/charities/${encodeURIComponent(campaignId)}/donate`, { amount }).catch(() => {/* */});

    return { success: true };
  }
}

export const donationService = new DonationService();
