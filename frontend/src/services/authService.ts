import { AuthState, UserProfile } from '../types';

const AUTH_STORAGE_KEY = 'zova_auth_state';

const DEFAULT_GUEST: UserProfile = {
  id: 'usr_demo_88',
  email: 'alex.dev@zova.app',
  fullName: 'Alex Vance',
  avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
  role: 'user',
  walletBalance: 250.00,
  currency: 'EUR'
};

class AuthService {
  private state: AuthState;
  private listeners: Array<(state: AuthState) => void> = [];

  constructor() {
    const stored = localStorage.getItem(AUTH_STORAGE_KEY);
    if (stored) {
      try {
        this.state = JSON.parse(stored);
      } catch {
        this.state = { isAuthenticated: true, user: DEFAULT_GUEST, token: 'jwt_mock_token_initial' };
      }
    } else {
      this.state = { isAuthenticated: true, user: DEFAULT_GUEST, token: 'jwt_mock_token_initial' };
      this.saveState();
    }
  }

  public getState(): AuthState {
    return this.state;
  }

  public subscribe(fn: (state: AuthState) => void): () => void {
    this.listeners.push(fn);
    return () => {
      this.listeners = this.listeners.filter(l => l !== fn);
    };
  }

  private notify(): void {
    this.saveState();
    this.listeners.forEach(fn => fn(this.state));
  }

  private saveState(): void {
    localStorage.setItem(AUTH_STORAGE_KEY, JSON.stringify(this.state));
  }

  public async login(email: string, pass: string): Promise<{ success: boolean; error?: string }> {
    await new Promise(r => setTimeout(r, 400)); // Simulate API network latency

    if (!email || !pass) {
      return { success: false, error: 'Veuillez remplir l\'adresse email et le mot de passe.' };
    }

    if (pass.length < 4) {
      return { success: false, error: 'Le mot de passe doit contenir au moins 4 caractères.' };
    }

    const user: UserProfile = {
      id: `usr_${Math.random().toString(36).substring(2, 9)}`,
      email,
      fullName: email.split('@')[0].toUpperCase(),
      avatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150&auto=format&fit=crop&q=80',
      role: 'user',
      walletBalance: 250.00,
      currency: 'EUR'
    };

    this.state = {
      isAuthenticated: true,
      user,
      token: `jwt_token_${Date.now()}`
    };

    this.notify();
    return { success: true };
  }

  public async register(fullName: string, email: string, pass: string): Promise<{ success: boolean; error?: string }> {
    await new Promise(r => setTimeout(r, 500));

    if (!fullName || !email || !pass) {
      return { success: false, error: 'Tous les champs sont obligatoires.' };
    }

    if (!email.includes('@')) {
      return { success: false, error: 'Adresse email invalide.' };
    }

    const newUser: UserProfile = {
      id: `usr_${Math.random().toString(36).substring(2, 9)}`,
      email,
      fullName,
      avatarUrl: `https://api.dicebear.com/7.x/avataaars/svg?seed=${encodeURIComponent(fullName)}`,
      role: 'user',
      walletBalance: 150.00, // Bonus de bienvenue !
      currency: 'EUR'
    };

    this.state = {
      isAuthenticated: true,
      user: newUser,
      token: `jwt_token_new_${Date.now()}`
    };

    this.notify();
    return { success: true };
  }

  public logout(): void {
    this.state = {
      isAuthenticated: false,
      user: null,
      token: null
    };
    this.notify();
  }

  public updateBalance(newBalance: number): void {
    if (this.state.user) {
      this.state.user.walletBalance = newBalance;
      this.notify();
    }
  }
}

export const authService = new AuthService();
