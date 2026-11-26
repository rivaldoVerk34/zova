// ============================================================
// ZOVA Frontend — src/services/authService.ts
// Authentification réelle via l'API ZOVA (JWT RS256).
// Stockage sécurisé : sessionStorage (onglet) + localStorage
// pour le refreshToken httpOnly-like (best effort web).
// ============================================================

import { AuthState, UserProfile } from '../types';

const AUTH_STORAGE_KEY = 'zova_auth_state';
const API_BASE = '/api/v1'; // proxied via Vite → localhost:3001

// ── Helpers stockage ──────────────────────────────────────

function saveState(state: AuthState): void {
  try {
    localStorage.setItem(AUTH_STORAGE_KEY, JSON.stringify(state));
  } catch {/* quota exceeded — ignore */}
}

function loadState(): AuthState | null {
  try {
    const raw = localStorage.getItem(AUTH_STORAGE_KEY);
    if (!raw) return null;
    return JSON.parse(raw) as AuthState;
  } catch {
    return null;
  }
}

function clearState(): void {
  localStorage.removeItem(AUTH_STORAGE_KEY);
}

// ── Types ─────────────────────────────────────────────────

interface LoginPayload  { identifier: string; password: string; }
interface RegisterPayload { username: string; email?: string; phoneNumber?: string; password: string; }

interface BackendAuthResponse {
  success?: boolean;
  accessToken?: string;
  refreshToken?: string;
  user?: {
    id: string;
    username: string;
    email?: string;
    phone_number?: string;
    avatar_url?: string;
    role?: string;
    is_verified_seller?: boolean;
  };
  message?: string;
}

// ── Service ───────────────────────────────────────────────

class AuthService {
  private state: AuthState;
  private listeners: Array<(state: AuthState) => void> = [];

  constructor() {
    const stored = loadState();
    if (stored?.token && stored?.user) {
      this.state = stored;
    } else {
      this.state = { isAuthenticated: false, user: null, token: null };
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
    saveState(this.state);
    this.listeners.forEach(fn => fn(this.state));
  }

  // ── Connexion ─────────────────────────────────────────

  public async login(identifier: string, password: string): Promise<{ success: boolean; error?: string }> {
    if (!identifier.trim() || !password) {
      return { success: false, error: 'Veuillez remplir tous les champs.' };
    }

    try {
      const payload: LoginPayload = { identifier: identifier.trim(), password };
      const res = await fetch(`${API_BASE}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      let data: BackendAuthResponse;
      try { data = await res.json(); }
      catch { return { success: false, error: 'Réponse serveur invalide.' }; }

      if (!res.ok) {
        return { success: false, error: data.message ?? `Erreur ${res.status}` };
      }

      if (!data.accessToken || !data.user) {
        return { success: false, error: 'Réponse d\'authentification incomplète.' };
      }

      const user: UserProfile = this._mapUser(data.user);
      this.state = { isAuthenticated: true, user, token: data.accessToken };

      // Stocke aussi le refreshToken pour renouveler silencieusement
      if (data.refreshToken) {
        try { localStorage.setItem('zova_refresh_token', data.refreshToken); } catch {/* */}
      }

      this.notify();
      return { success: true };
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : String(err);
      console.error('[AuthService.login]', msg);
      return { success: false, error: 'Connexion au serveur impossible. Vérifiez que le backend est démarré.' };
    }
  }

  // ── Inscription ───────────────────────────────────────

  public async register(
    username: string,
    email: string,
    password: string,
    phoneNumber?: string
  ): Promise<{ success: boolean; error?: string }> {
    if (!username.trim() || (!email.trim() && !phoneNumber?.trim()) || !password) {
      return { success: false, error: 'Tous les champs obligatoires doivent être remplis.' };
    }

    if (!/^[a-zA-Z0-9._]{3,30}$/.test(username.trim())) {
      return { success: false, error: 'Pseudo : 3-30 caractères, lettres/chiffres/._' };
    }

    if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return { success: false, error: 'Adresse email invalide.' };
    }

    if (password.length < 8 || !/[A-Z]/.test(password) || !/[a-z]/.test(password) || !/\d/.test(password)) {
      return { success: false, error: 'Mot de passe : 8+ caractères, 1 majuscule, 1 minuscule, 1 chiffre.' };
    }

    try {
      const payload: RegisterPayload = {
        username: username.trim(),
        password,
        ...(email.trim() ? { email: email.trim().toLowerCase() } : {}),
        ...(phoneNumber?.trim() ? { phoneNumber: phoneNumber.trim() } : {}),
      };

      const res = await fetch(`${API_BASE}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      let data: BackendAuthResponse;
      try { data = await res.json(); }
      catch { return { success: false, error: 'Réponse serveur invalide.' }; }

      if (!res.ok) {
        // Erreurs de validation détaillées du backend (express-validator)
        if ((data as any).errors?.length) {
          const msgs = ((data as any).errors as Array<{ msg: string }>).map(e => e.msg).join(' • ');
          return { success: false, error: msgs };
        }
        return { success: false, error: data.message ?? `Erreur ${res.status}` };
      }

      if (!data.accessToken || !data.user) {
        return { success: false, error: 'Réponse d\'inscription incomplète.' };
      }

      const user: UserProfile = this._mapUser(data.user);
      this.state = { isAuthenticated: true, user, token: data.accessToken };

      if (data.refreshToken) {
        try { localStorage.setItem('zova_refresh_token', data.refreshToken); } catch {/* */}
      }

      this.notify();
      return { success: true };
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : String(err);
      console.error('[AuthService.register]', msg);
      return { success: false, error: 'Connexion au serveur impossible. Vérifiez que le backend est démarré.' };
    }
  }

  // ── Refresh silencieux ────────────────────────────────

  public async tryRefresh(): Promise<boolean> {
    const refreshToken = localStorage.getItem('zova_refresh_token');
    if (!refreshToken) return false;
    try {
      const res = await fetch(`${API_BASE}/auth/refresh`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refreshToken }),
      });
      if (!res.ok) { this.logout(); return false; }
      const data: BackendAuthResponse = await res.json();
      if (data.accessToken) {
        this.state = { ...this.state, token: data.accessToken };
        this.notify();
        return true;
      }
    } catch {/* réseau indisponible */}
    return false;
  }

  // ── Déconnexion ───────────────────────────────────────

  public logout(): void {
    // Fire-and-forget logout côté serveur
    const token = this.state.token;
    if (token) {
      fetch(`${API_BASE}/auth/logout`, {
        method: 'POST',
        headers: { 'Authorization': `Bearer ${token}`, 'Content-Type': 'application/json' },
      }).catch(() => {/* ignore si offline */});
    }

    clearState();
    localStorage.removeItem('zova_refresh_token');
    this.state = { isAuthenticated: false, user: null, token: null };
    this.notify();
  }

  // ── Mise à jour solde ─────────────────────────────────

  public updateBalance(newBalance: number): void {
    if (this.state.user) {
      this.state = { ...this.state, user: { ...this.state.user, walletBalance: newBalance } };
      this.notify();
    }
  }

  // ── Mapper user backend → UserProfile ─────────────────

  private _mapUser(u: NonNullable<BackendAuthResponse['user']>): UserProfile {
    const role: UserProfile['role'] =
      u.role === 'admin' ? 'admin' : u.role === 'merchant' || u.role === 'seller' ? 'merchant' : 'user';
    return {
      id: String(u.id),
      email: u.email ?? '',
      fullName: u.username,
      avatarUrl: u.avatar_url ?? `https://api.dicebear.com/7.x/avataaars/svg?seed=${encodeURIComponent(u.username)}`,
      role,
      walletBalance: 0,   // chargé séparément via walletApi
      currency: 'XOF',    // devise par défaut ZOVA
    };
  }
}

export const authService = new AuthService();
