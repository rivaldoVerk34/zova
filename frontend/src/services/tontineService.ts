// ============================================================
// ZOVA Frontend — src/services/tontineService.ts
// Tontines réelles connectées à /api/v1/tontines (aucune donnée fictive).
// ============================================================

import { api } from './api';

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
  private activeTontines: TontineGroup[] = [];

  public getGroups(): TontineGroup[] {
    return this.activeTontines;
  }

  public async fetchGroups(): Promise<TontineGroup[]> {
    try {
      const res = await api.get<{ success?: boolean; data?: any[] }>('/api/v1/tontines');
      const rows = Array.isArray(res?.data) ? res.data : [];
      this.activeTontines = rows.map((t: any) => ({
        id: String(t.id),
        name: t.title ?? t.name ?? 'Tontine',
        targetAmount: Number(t.target_amount ?? 0),
        contributionAmount: Number(t.contribution_amount ?? 0),
        frequency: t.frequency === 'weekly' ? 'weekly' : 'monthly',
        totalMembers: Number(t.max_members ?? t.total_members ?? 0),
        currentCycle: Number(t.current_cycle ?? 1),
        members: Array.isArray(t.members)
          ? t.members.map((m: any, idx: number) => ({
              name: m.username ?? m.name ?? `Membre ${idx + 1}`,
              avatar: m.avatar_url ?? '',
              hasPaid: Boolean(m.has_paid),
              turnPosition: Number(m.turn_position ?? idx + 1),
            }))
          : [],
      }));
    } catch {
      // Hors-ligne ou non authentifié
    }
    return this.activeTontines;
  }

  public joinTontine(groupName: string, monthlyAmount: number): TontineGroup {
    const newGroup: TontineGroup = {
      id: `tontine-${Date.now()}`,
      name: groupName,
      targetAmount: monthlyAmount * 4,
      contributionAmount: monthlyAmount,
      frequency: 'monthly',
      totalMembers: 1,
      currentCycle: 1,
      members: [
        { name: 'Vous', avatar: '', hasPaid: false, turnPosition: 1 },
      ],
    };
    this.activeTontines.push(newGroup);
    api.post('/api/v1/tontines', {
      title: groupName,
      contributionAmount: monthlyAmount,
      frequency: 'monthly',
    }).catch(() => {/* */});
    return newGroup;
  }
}

export const tontineService = new TontineService();
