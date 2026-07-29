import { CharityCampaign } from '../types';
import { walletService } from './walletService';

const CAMPAIGNS: CharityCampaign[] = [
  {
    id: 'camp_1',
    title: 'Reforestation Massive de l\'Amazonie',
    organization: 'ONG Earth Re-Green Global',
    targetAmount: 50000,
    raisedAmount: 34250,
    donorsCount: 1420,
    category: 'Environnement',
    imageUrl: 'https://images.unsplash.com/photo-1511497584788-876761c1298b?w=600&auto=format&fit=crop&q=80',
    description: 'Objectif : Planter 100 000 arbres pour restaurer la biodiversité et combattre le réchauffement climatique.'
  },
  {
    id: 'camp_2',
    title: 'Accès à l\'Eau Potable en Zone Rurale',
    organization: 'Water For All Foundation',
    targetAmount: 30000,
    raisedAmount: 21400,
    donorsCount: 890,
    category: 'Santé & Humanitaire',
    imageUrl: 'https://images.unsplash.com/photo-1541544741938-0af808871cc0?w=600&auto=format&fit=crop&q=80',
    description: 'Construction de puits solaires et de stations de purification d\'eau pour 15 villages.'
  },
  {
    id: 'camp_3',
    title: 'Éducation Numérique pour la Jeunesse',
    organization: 'Global Tech Education Fund',
    targetAmount: 25000,
    raisedAmount: 18900,
    donorsCount: 650,
    category: 'Éducation',
    imageUrl: 'https://images.unsplash.com/photo-1509062522246-3755977927d7?w=600&auto=format&fit=crop&q=80',
    description: 'Fourniture de tablettes, ordinateurs et formations en programmation aux écoles défavorisées.'
  }
];

class DonationService {
  private campaigns: CharityCampaign[] = CAMPAIGNS;

  public getCampaigns(): CharityCampaign[] {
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

    return { success: true };
  }
}

export const donationService = new DonationService();
