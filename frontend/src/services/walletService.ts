// ============================================================
// ZOVA Frontend — src/services/walletService.ts
// Service portefeuille connecté à l'API backend.
// Fallback gracieux sur localStorage si l'API n'est pas
// disponible (mode design-system / offline).
// ============================================================

import { WalletTransaction } from '../types';
import { authService } from './authService';
import { walletApi, ApiTransaction, ApiError } from './api';

const WALLET_STORAGE_KEY = 'zova_wallet_transactions';

/** Convertit une transaction API → format interne WalletTransaction */
function mapApiTx(tx: ApiTransaction): WalletTransaction {
  const amount = typeof tx.amount === 'string' ? parseFloat(tx.amount) : tx.amount;
  return {
    id: tx.id,
    type: tx.type as WalletTransaction['type'],
    amount,
    description: tx.gateway_name ?? tx.type,
    status: tx.status as WalletTransaction['status'],
    timestamp: tx.created_at,
  };
}

/** Transactions de démonstration (affichées uniquement si l'API est injoignable) */
const FALLBACK_TRANSACTIONS: WalletTransaction[] = [
  {
    id: 'tx_demo_01',
    type: 'deposit' as any,
    amount: 0,
    description: '— Connecte-toi pour voir ton historique réel —',
    status: 'pending',
    timestamp: new Date().toISOString(),
  },
];

class WalletService {
  private _transactions: WalletTransaction[] = [];
  private _loaded = false;

  // ── Lecture locale (utile pour sync UI immédiate) ────────────────
  public getTransactions(): WalletTransaction[] {
    if (!this._loaded) {
      // Données persistées lors du dernier fetch réussi
      try {
        const stored = localStorage.getItem(WALLET_STORAGE_KEY);
        this._transactions = stored ? JSON.parse(stored) : FALLBACK_TRANSACTIONS;
      } catch {
        this._transactions = FALLBACK_TRANSACTIONS;
      }
    }
    return this._transactions;
  }

  // ── Fetch depuis l'API backend ───────────────────────────────────
  public async fetchWallet(): Promise<{ balance: number; transactions: WalletTransaction[] }> {
    try {
      const data = await walletApi.getWallet();
      this._transactions = data.transactions.map(mapApiTx);
      this._loaded = true;
      // Mise en cache pour affichage instantané au prochain chargement
      localStorage.setItem(WALLET_STORAGE_KEY, JSON.stringify(this._transactions));

      // Mettre à jour le solde dans authService (affichage dans le header)
      const user = authService.getState().user;
      if (user) authService.updateBalance(data.balance);

      return { balance: data.balance, transactions: this._transactions };
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) {
        // Session expirée — ne pas polluer la console
      } else {
        console.warn('[WalletService] API indisponible, utilisation du cache local.', err);
      }
      return {
        balance: authService.getState().user?.walletBalance ?? 0,
        transactions: this.getTransactions(),
      };
    }
  }

  // ── Retrait ──────────────────────────────────────────────────────
  public async withdraw(amount: number, paymentMethodId: string): Promise<{ success: boolean; message: string }> {
    if (amount <= 0) return { success: false, message: 'Montant invalide.' };

    try {
      const res = await walletApi.withdraw(amount, paymentMethodId);
      // Rafraîchir après succès
      await this.fetchWallet();
      return res;
    } catch (err) {
      const msg = err instanceof ApiError ? err.message : 'Erreur réseau. Réessaie.';
      return { success: false, message: msg };
    }
  }

  // ── Achat coins ──────────────────────────────────────────────────
  public async buyCoins(
    packageId: string,
    provider: 'fedapay' | 'nowpayments',
    payCurrency?: string
  ): Promise<{ checkout_url?: string; pay_address?: string }> {
    return walletApi.buyCoins(packageId, provider, payCurrency);
  }

  // ── Méthodes de compatibilité (design-system showcase) ──────────
  /** @deprecated Utiliser withdraw() async pour la production. */
  public topUp(amount: number): boolean {
    const user = authService.getState().user;
    if (!user || amount <= 0) return false;
    const newTx: WalletTransaction = {
      id: `tx_${Math.random().toString(36).substring(2, 9)}`,
      type: 'deposit' as any,
      amount,
      description: 'Rechargement (local)',
      status: 'completed',
      timestamp: new Date().toISOString(),
    };
    this._transactions.unshift(newTx);
    localStorage.setItem(WALLET_STORAGE_KEY, JSON.stringify(this._transactions));
    authService.updateBalance(user.walletBalance + amount);
    return true;
  }

  /** @deprecated Utiliser withdraw() async pour la production. */
  public deduct(amount: number, description: string, type: 'donation' | 'purchase' | 'gift', recipient?: string): boolean {
    const user = authService.getState().user;
    if (!user || user.walletBalance < amount) return false;
    const newTx: WalletTransaction = {
      id: `tx_${Math.random().toString(36).substring(2, 9)}`,
      type,
      amount,
      description,
      status: 'completed',
      timestamp: new Date().toISOString(),
      recipient,
    };
    this._transactions.unshift(newTx);
    localStorage.setItem(WALLET_STORAGE_KEY, JSON.stringify(this._transactions));
    authService.updateBalance(user.walletBalance - amount);
    return true;
  }
}

export const walletService = new WalletService();

// Auto-fetch au démarrage (non bloquant)
walletService.fetchWallet().catch(() => {/* silencieux */});
