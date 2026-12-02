// ============================================================
// ZOVA Frontend — src/services/api.ts
// Client HTTP léger pour communiquer avec le backend ZOVA.
// URL configurée via la variable d'env VITE_API_URL (ou fallback
// sur l'API locale port 3001).
// ============================================================

const API_BASE = (typeof import.meta !== 'undefined' && (import.meta as any).env?.VITE_API_URL)
  ? (import.meta as any).env.VITE_API_URL
  : 'http://localhost:3001';

export class ApiError extends Error {
  constructor(public status: number, message: string, public data?: unknown) {
    super(message);
    this.name = 'ApiError';
  }
}

/** Récupère le token JWT depuis le localStorage (clé utilisée par authService). */
function getToken(): string | null {
  try {
    const raw = localStorage.getItem('zova_auth_state');
    if (!raw) return null;
    const parsed = JSON.parse(raw) as { token?: string };
    return parsed.token ?? null;
  } catch {
    return null;
  }
}

async function request<T>(
  method: string,
  path: string,
  body?: unknown,
  options: RequestInit = {}
): Promise<T> {
  const token = getToken();
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...(options.headers as Record<string, string> ?? {}),
  };
  if (token) headers['Authorization'] = `Bearer ${token}`;

  const res = await fetch(`${API_BASE}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
    ...options,
  });

  let json: unknown;
  try {
    json = await res.json();
  } catch {
    json = null;
  }

  if (!res.ok) {
    const msg = (json as any)?.message ?? `HTTP ${res.status}`;
    throw new ApiError(res.status, msg, json);
  }

  return json as T;
}

// ── Méthodes exposées ──────────────────────────────────────

export const api = {
  get:    <T>(path: string)                       => request<T>('GET',    path),
  post:   <T>(path: string, body?: unknown)       => request<T>('POST',   path, body),
  put:    <T>(path: string, body?: unknown)       => request<T>('PUT',    path, body),
  patch:  <T>(path: string, body?: unknown)       => request<T>('PATCH',  path, body),
  delete: <T>(path: string)                       => request<T>('DELETE', path),
};

// ── Endpoints wallet ──────────────────────────────────────

export interface ApiTransaction {
  id: string;
  type: string;
  amount: string | number;
  currency_code: string;
  status: string;
  gateway_name: string | null;
  reference_number: string;
  created_at: string;
}

export interface ApiWalletResponse {
  balance: number;
  currency: string;
  transactions: ApiTransaction[];
}

export const walletApi = {
  /** Solde fiat + historique transactions */
  getWallet: (): Promise<ApiWalletResponse> =>
    api.get<ApiWalletResponse>('/api/v1/payments/wallet'),

  /** Lancer un retrait */
  withdraw: (amount: number, paymentMethodId: string): Promise<{ success: boolean; message: string }> =>
    api.post('/api/v1/payments/wallet/withdraw', { amount, paymentMethodId }),

  /** Acheter des coins ZOVA */
  buyCoins: (packageId: string, provider: 'fedapay' | 'nowpayments', payCurrency?: string): Promise<{ checkout_url?: string; pay_address?: string }> =>
    api.post('/api/v1/payments/coins/buy', { packageId, provider, payCurrency }),

  /** Solde coins */
  getCoinBalance: (): Promise<{ balance: number }> =>
    api.get<{ balance: number }>('/api/v1/payments/coins/balance'),
};

