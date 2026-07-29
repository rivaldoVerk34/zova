import { ApiResponse, ProductItem, ViewState } from '../types';

const MOCK_PRODUCTS: ProductItem[] = [
  {
    id: 'prod_101',
    title: 'Casque Audio Sans Fil Pro Studio',
    category: 'Électronique',
    price: 249.99,
    rating: 4.8,
    stock: 45,
    status: 'in_stock',
    imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=80',
    description: 'Réduction de bruit active hybride ANC, 40 heures d\'autonomie, son HD sans perte.'
  },
  {
    id: 'prod_102',
    title: 'Montre Connectée Ultra Fit X',
    category: 'Wearables',
    price: 199.00,
    rating: 4.6,
    stock: 8,
    status: 'low_stock',
    imageUrl: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500&auto=format&fit=crop&q=80',
    description: 'Capteur cardiaque PPG avancé, étanche 50m, écran OLED Always-On.'
  },
  {
    id: 'prod_103',
    title: 'Objectif Photo 85mm F/1.4 Art',
    category: 'Photo & Vidéo',
    price: 899.00,
    rating: 4.9,
    stock: 0,
    status: 'out_of_stock',
    imageUrl: 'https://images.unsplash.com/photo-1617005082133-548c4dd27f35?w=500&auto=format&fit=crop&q=80',
    description: 'Bokeh d\'exception, piqué haute résolution pour portraits professionnels.'
  },
  {
    id: 'prod_104',
    title: 'Clavier Mécanique RGB Wireless',
    category: 'Informatique',
    price: 149.50,
    rating: 4.7,
    stock: 120,
    status: 'in_stock',
    imageUrl: 'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500&auto=format&fit=crop&q=80',
    description: 'Switches hotswap tactiles, châssis en aluminium anodisé, rétroéclairage per-key.'
  }
];

export async function fetchProducts(simulatedState: ViewState, searchFilter: string = ''): Promise<ApiResponse<ProductItem[]>> {
  // Simulate network latency (400ms)
  await new Promise((resolve) => setTimeout(resolve, 400));

  if (simulatedState === 'error') {
    return {
      success: false,
      error: {
        code: 'API_GATEWAY_TIMEOUT',
        message: 'Impossible de joindre le microservice Catalogue (HTTP 503). Service temporairement indisponible.',
        details: 'Circuit Breaker OPEN after 5 failed consecutive retries.'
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

  // Filter products by query if provided
  let results = MOCK_PRODUCTS;
  if (searchFilter.trim().length > 0) {
    const q = searchFilter.toLowerCase();
    results = results.filter(p => p.title.toLowerCase().includes(q) || p.category.toLowerCase().includes(q));
  }

  return {
    success: true,
    data: results,
    meta: {
      timestamp: new Date().toISOString(),
      request_id: `req_${Math.random().toString(36).substring(2, 9)}`
    }
  };
}
