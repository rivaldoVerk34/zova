export interface TontineGroup {
  id: string;
  name: string;
  targetAmount: number;
  contributionAmount: number;
  frequency: 'weekly' | 'monthly';
  totalMembers: number;
  currentCycle: number;
  members: Array<{
    name: string;
    avatar: string;
    hasPaid: boolean;
    turnPosition: number;
  }>;
}

class TontineService {
  private activeTontines: TontineGroup[] = [
    {
      id: 'tontine-1',
      name: 'Tontine Entrepreneurs Cotonou & Lagos',
      targetAmount: 800,
      contributionAmount: 200,
      frequency: 'weekly',
      totalMembers: 4,
      currentCycle: 2,
      members: [
        { name: 'Koffi A.', avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80', hasPaid: true, turnPosition: 1 },
        { name: 'Vous (Acheteur)', avatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80', hasPaid: true, turnPosition: 2 },
        { name: 'Amina Diallo', avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80', hasPaid: true, turnPosition: 3 },
        { name: 'Chinedu O.', avatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80', hasPaid: false, turnPosition: 4 }
      ]
    }
  ];

  public getGroups(): TontineGroup[] {
    return this.activeTontines;
  }

  public joinTontine(groupName: string, monthlyAmount: number): TontineGroup {
    const newGroup: TontineGroup = {
      id: 'tontine-' + Date.now(),
      name: groupName,
      targetAmount: monthlyAmount * 4,
      contributionAmount: monthlyAmount,
      frequency: 'monthly',
      totalMembers: 4,
      currentCycle: 1,
      members: [
        { name: 'Vous (Acheteur)', avatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80', hasPaid: true, turnPosition: 1 },
        { name: 'Mamadou K.', avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80', hasPaid: true, turnPosition: 2 },
        { name: 'Grace N.', avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80', hasPaid: false, turnPosition: 3 },
        { name: 'Idrissa B.', avatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80', hasPaid: false, turnPosition: 4 }
      ]
    };
    this.activeTontines.push(newGroup);
    return newGroup;
  }
}

export const tontineService = new TontineService();
