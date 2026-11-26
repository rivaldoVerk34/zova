// ============================================================
// ZOVA Frontend — src/services/mockApi.ts
// Client catalogue produits connecté à l'API réelle (/api/v1/products).
// Aucun produit fictif ni image codée en dur.
// ============================================================

import { ViewState } from '../types';
import { api } from './api';

export interface ProductCardItem {
  id: string;
  title: string;
  description: string;
  price: number;
  currency: string;
  imageUrl: string;
  category: string;
  rating: number;
  status: 'in_stock' | 'low_stock' | 'out_of_stock';
}

export interface ProductsResponse {
  success: boolean;
  data?: ProductCardItem[];
  error?: { message: string; code?: string };
}

export async function fetchProducts(state: ViewState, searchQuery: string = ''): Promise<ProductsResponse> {
  if (state === 'empty') {
    return { success: true, data: [] };
  }
  if (state === 'error') {
    return { success: false, error: { message: 'Service catalogue indisponible', code: 'API_ERROR' } };
  }

  try {
    const qs = new URLSearchParams();
    if (searchQuery.trim()) qs.set('search', searchQuery.trim());
    const query = qs.toString() ? `?${qs.toString()}` : '';
    const json = await api.get<{ success?: boolean; data?: any[] }>(`/api/v1/products${query}`);
    const rows = Array.isArray(json?.data) ? json.data : [];

    const mapped: ProductCardItem[] = rows.map((p: any) => {
      const stock = Number(p.total_stock ?? p.stock ?? 10);
      const status: ProductCardItem['status'] =
        stock <= 0 ? 'out_of_stock' : stock <= 5 ? 'low_stock' : 'in_stock';
      return {
        id: String(p.id),
        title: p.name ?? p.title ?? 'Produit',
        description: p.description ?? '',
        price: Number(p.base_price ?? p.price ?? 0),
        currency: p.currency_code ?? 'USD',
        imageUrl: p.image_url || p.primary_image || '',
        category: p.category_name ?? p.category ?? 'Général',
        rating: Number(p.rating ?? p.average_rating ?? 0),
        status,
      };
    });

    return { success: true, data: mapped };
  } catch (err: any) {
    return {
      success: false,
      error: { message: err?.message || 'Impossible de charger les produits', code: 'NETWORK_ERROR' },
    };
  }
}
