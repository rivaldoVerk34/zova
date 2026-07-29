import { WalletTransaction } from '../types';
import { authService } from './authService';

const WALLET_STORAGE_KEY = 'zova_wallet_transactions';

const INITIAL_TRANSACTIONS: WalletTransaction[] = [
  {
    id: 'tx_101',
    type: 'deposit',
    amount: 250.00,
    description: 'Rechargement de compte par Carte Bancaire',
    status: 'completed',
    timestamp: new Date(Date.now() - 3600000 * 24).toISOString()
  },
  {
    id: 'tx_102',
    type: 'donation',
    amount: 25.00,
    description: 'Don à la campagne Reforestation Amazone',
    status: 'completed',
    timestamp: new Date(Date.now() - 3600000 * 12).toISOString(),
    recipient: 'ONG Earth Re-Green'
  }
];

class WalletService {
  private transactions: WalletTransaction[] = [];

  constructor() {
    const stored = localStorage.getItem(WALLET_STORAGE_KEY);
    if (stored) {
      try {
        this.transactions = JSON.parse(stored);
      } catch {
        this.transactions = INITIAL_TRANSACTIONS;
      }
    } else {
      this.transactions = INITIAL_TRANSACTIONS;
      this.save();
    }
  }

  private save(): void {
    localStorage.setItem(WALLET_STORAGE_KEY, JSON.stringify(this.transactions));
  }

  public getTransactions(): WalletTransaction[] {
    return this.transactions;
  }

  public topUp(amount: number): boolean {
    if (amount <= 0) return false;

    const user = authService.getState().user;
    if (!user) return false;

    const newTx: WalletTransaction = {
      id: `tx_${Math.random().toString(36).substring(2, 9)}`,
      type: 'deposit',
      amount,
      description: 'Rechargement de portefeuille sécurisé',
      status: 'completed',
      timestamp: new Date().toISOString()
    };

    this.transactions.unshift(newTx);
    this.save();

    authService.updateBalance(user.walletBalance + amount);
    return true;
  }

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
      recipient
    };

    this.transactions.unshift(newTx);
    this.save();

    authService.updateBalance(user.walletBalance - amount);
    return true;
  }
}

export const walletService = new WalletService();
