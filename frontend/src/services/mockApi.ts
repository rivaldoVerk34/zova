import { ApiResponse, ProductItem, ViewState } from '../types';

const API_BASE_URL = (typeof import.meta !== 'undefined' && (import.meta as any).env?.VITE_API_URL)
  ? `${(import.meta as any).env.VITE_API_URL}/api/v1`
  : 'http://localhost:3001/api/v1';

export async function fetchProducts(simulatedState: ViewState, searchFilter: string = ''): Promise<ApiResponse<ProductItem[]>> {
  if (simulatedState === 'error') {
    return {
      success: false,
      error: {
        code: 'API_GATEWAY_TIMEOUT',
        message: 'Erreur réseau simulée (mode test de panne).',
        details: 'Simulated Circuit Breaker error for test state UI resilience.'
      },
      meta: {
        timestamp: new Date().toISOString(),
        request_id: `req_${Math.random().toString(36).substring(2, 9)}`
      }
    };
  }

  if (simulatedState === 'empty') {
    return {
      success: true,
      data: [],
      meta: {
        timestamp: new Date().toISOString(),
        request_id: `req_${Math.random().toString(36).substring(2, 9)}`
      }
    };
  }

  try {
    const url = new URL(`${API_BASE_URL}/commerce/products`);
    if (searchFilter.trim()) {
      url.searchParams.set('q', searchFilter.trim());
    }

    const response = await fetch(url.toString());
    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    const json = await response.json();
    const rawProducts = json.data || [];

    const products: ProductItem[] = rawProducts.map((p: any) => ({
      id: p.id,
      title: p.title || p.name || 'Produit ZOVA',
      category: p.category_name || p.category || 'Général',
      price: parseFloat(p.base_price || p.price || 0),
      rating: parseFloat(p.rating || 4.8),
      stock: parseInt(p.stock || p.stock_quantity || 10, 10),
      status: (p.stock || 10) > 10 ? 'in_stock' : (p.stock > 0 ? 'low_stock' : 'out_of_stock'),
      imageUrl: p.image_url || p.primary_image || 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=80',
      description: p.description || 'Produit authentique vérifié sur ZOVA Social Commerce.',
    }));

    return {
      success: true,
      data: products,
      meta: {
        timestamp: new Date().toISOString(),
        request_id: `req_${Math.random().toString(36).substring(2, 9)}`
      }
    };
  } catch (error: any) {
    console.warn('⚠️ Requête backend /commerce/products échouée, retour d\'un tableau vide:', error);
    return {
      success: true,
      data: [],
      meta: {
        timestamp: new Date().toISOString(),
        request_id: `req_err_${Date.now()}`
      }
    };
  }
}
