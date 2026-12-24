import * as escrow from './escrowRelease.js';
import * as commerceRepo from './commerce.repository.js';
import { uploadProductImageToCloudinary } from './productImage.gateway.js';
import {
  toCategoryDTO,
  toProductListItemDTO,
  toProductDetailDTO,
} from './commerce.mapper.js';
import { AppError, NotFoundError, ForbiddenError, ValidationError } from '../core/errors/AppError.js';

export async function listCategories() {
  const cached = await commerceRepo.findCachedCategories();
  if (cached) return cached.map(toCategoryDTO);

  const rows = await commerceRepo.findActiveCategories();
  await commerceRepo.cacheCategories(rows);
  return rows.map(toCategoryDTO);
}

export async function listProducts(query) {
  const page   = parseInt(query.page || 1);
  const limit  = Math.min(parseInt(query.limit || 20), 50);
  const offset = (page - 1) * limit;

  const rows = await commerceRepo.findProducts({
    minPrice: parseFloat(query.minPrice || 0),
    maxPrice: parseFloat(query.maxPrice || 999999),
    categoryId: query.category || null,
    search: query.search || null,
    sortBy: query.sort || 'recent',
    limit, offset,
  });

  const total = await commerceRepo.countActiveProducts();

  return {
    data: rows.map(toProductListItemDTO),
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
  };
}

export async function getProduct(id) {
  const cached = await commerceRepo.findCachedProduct(id);
  if (cached) return toProductDetailDTO(cached);

  const row = await commerceRepo.findProductById(id);
  if (!row) throw new NotFoundError('Produit introuvable');

  await commerceRepo.incrementProductViews(id);
  await commerceRepo.cacheProduct(id, row, 300);

  return toProductDetailDTO(row);
}

function slugify(title) {
  return title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') + '-' + Date.now();
}

export async function createProduct(sellerId, data) {
  const slug = slugify(data.title);
  const product = await commerceRepo.createProduct(sellerId, { ...data, slug });
  await commerceRepo.bumpSellerProductCounter(sellerId);
  return product;
}

export async function createVariant(productId, sellerId, data) {
  const product = await commerceRepo.findOwnedProduct(productId, sellerId);
  if (!product) throw new ForbiddenError('Produit introuvable ou non autorisé');
  return commerceRepo.createVariant(productId, data);
}

export async function submitReview(productId, userId, data) {
  const review = await commerceRepo.upsertReview(productId, userId, data);
  await commerceRepo.recomputeProductRating(productId);
  return review;
}

async function buildCartDetails(items) {
  let total = 0;
  const details = [];

  for (const item of items) {
    const prod = await commerceRepo.findProductForCartLine(item.product_id, item.variant_id);
    if (prod) {
      const price = parseFloat(prod.price_override || prod.base_price);
      const subtotal = price * item.qty;
      total += subtotal;
      details.push({ ...item, product: prod, unit_price: price, subtotal });
    }
  }

  return { details, total };
}

export async function getMyCart(userId) {
  const cart = await commerceRepo.findActiveCart(userId);
  if (!cart) return { items: [], total: 0 };

  const { details, total } = await buildCartDetails(cart.items || []);

  return {
    id: cart.id,
    items: details,
    total: total.toFixed(2),
    couponCode: cart.coupon_code,
    discount: cart.discount_amount,
  };
}

export async function addToCart(userId, { productId, variantId, qty }) {
  let resolvedProductId = productId;

  if (!resolvedProductId && variantId) {
    const variant = await commerceRepo.findVariantWithProduct(variantId);
    if (!variant) throw new NotFoundError('Variante introuvable');
    resolvedProductId = variant.product_id;
  }

  if (!resolvedProductId) throw new ValidationError('productId ou variantId requis');

  const product = await commerceRepo.findActiveProduct(resolvedProductId);
  if (!product) throw new NotFoundError('Produit introuvable');

  if (variantId) {
    const variant = await commerceRepo.findVariantStock(variantId, resolvedProductId);
    if (!variant || variant.stock_quantity < qty) {
      throw new ValidationError('Stock insuffisant');
    }
  }

  const cart = await commerceRepo.findActiveCart(userId);
  let items = cart?.items || [];
  const idx = items.findIndex(i => i.product_id === resolvedProductId && i.variant_id === (variantId || null));

  if (idx >= 0) {
    items[idx].qty = Math.min(items[idx].qty + qty, 99);
  } else {
    items.push({ product_id: resolvedProductId, variant_id: variantId || null, qty, added_at: new Date().toISOString() });
  }

  await commerceRepo.saveCartItems(cart?.id, userId, items);
  return { itemsCount: items.length };
}

export async function updateCartItemQuantity(userId, productId, variantId, qty) {
  if (qty < 1 || qty > 99) throw new ValidationError('Quantité invalide (1-99)');
  const items = await commerceRepo.updateCartItemQty(userId, productId, variantId, qty);
  if (!items) throw new NotFoundError('Article introuvable dans le panier');
  return { itemsCount: items.length };
}

export async function clearCart(userId) {
  await commerceRepo.clearCartItems(userId);
}

export async function removeFromCart(userId, productId) {
  const cart = await commerceRepo.findActiveCart(userId);
  if (!cart) throw new NotFoundError('Panier introuvable');

  const items = (cart.items || []).filter(i => i.product_id !== productId);
  await commerceRepo.saveCartItems(cart.id, userId, items);
}

export async function createOrder(userId, { shippingAddressId, items, currencyCode }) {
  const address = await commerceRepo.findUserAddress(shippingAddressId, userId);
  if (!address) throw new NotFoundError('Adresse introuvable');

  const itemsBySeller = new Map();

  for (const item of items) {
    const prod = await commerceRepo.findProductForOrder(item.productId, item.variantId);
    if (!prod) throw new AppError(`Produit ${item.productId} introuvable`, 400, 'PRODUCT_NOT_FOUND');
    if (prod.stock_quantity !== null && prod.stock_quantity < item.qty) {
      throw new AppError(`Stock insuffisant pour ${prod.title}`, 400, 'INSUFFICIENT_STOCK');
    }

    const price = parseFloat(prod.price_override || prod.base_price);
    const total = price * item.qty;

    const orderItem = {
      product_id: prod.id,
      variant_id: prod.vid || null,
      seller_id: prod.seller_id,
      quantity: item.qty,
      unit_price: price,
      total_price: total,
      product_snapshot: JSON.stringify({ title: prod.title, images: prod.images, attributes: prod.attributes }),
    };

    if (!itemsBySeller.has(prod.seller_id)) {
      itemsBySeller.set(prod.seller_id, { items: [], subtotal: 0 });
    }
    const group = itemsBySeller.get(prod.seller_id);
    group.items.push(orderItem);
    group.subtotal += total;
  }

  const addressSnapshot = JSON.stringify(address);
  const orders = [];

  for (const [sellerId, group] of itemsBySeller) {
    const order = await commerceRepo.createOrderWithItems(
      userId, sellerId, group.subtotal, currencyCode, shippingAddressId, addressSnapshot, group.items
    );
    orders.push(order);
  }

  return orders;
}


export async function listMyOrders(userId, page, limit) {
  const offset = (page - 1) * limit;
  return commerceRepo.findMyOrders(userId, limit, offset);
}

export async function getOrder(orderId, userId) {
  const order = await commerceRepo.findOrderById(orderId, userId);
  if (!order) throw new NotFoundError('Commande introuvable');
  return order;
}

export async function cancelOrder(orderId, buyerId) {
  const result = await commerceRepo.cancelOrder(orderId, buyerId);
  if (!result.found) throw new NotFoundError('Commande introuvable');
  if (!result.cancellable) throw new AppError('Seules les commandes en attente peuvent être annulées', 400, 'ORDER_NOT_CANCELLABLE');
  return { cancelled: true };
}

export async function confirmReceipt(orderId, buyerId) {
  const result = await escrow.releaseByBuyer(orderId, buyerId);
  if (!result.found) throw new NotFoundError('Commande ou séquestre introuvable');
  if (!result.released) {
    throw new AppError(`Fonds déjà ${result.status === 'released' ? 'libérés' : result.status}`, 400, 'ESCROW_NOT_HELD');
  }
  return { confirmed: true, amountReleased: result.amount };
}

export async function fileDispute(orderId, buyerId, reason) {
  if (!reason || !reason.trim()) throw new ValidationError('Le motif du litige est requis');

  const result = await commerceRepo.fileDispute(orderId, buyerId, reason.trim());
  if (!result.found) throw new NotFoundError('Commande ou séquestre introuvable');
  if (!result.filed) {
    throw new AppError(`Impossible d'ouvrir un litige (statut actuel: ${result.status})`, 400, 'ESCROW_NOT_HELD');
  }
  return { disputed: true };
}

export async function listDisputes() {
  return commerceRepo.findDisputedHolds();
}

export async function generateEscrowQr(holdId, sellerId) {
  const result = await commerceRepo.generateEscrowQrToken(holdId, sellerId);
  if (!result.found) throw new NotFoundError('Séquestre introuvable, déjà libéré, ou tu n\'en es pas le vendeur');
  return { qrToken: result.token, payloadString: result.token };
}

export async function verifyEscrowQrScan(qrToken, buyerId) {
  const result = await escrow.releaseByQr(qrToken, buyerId);
  if (!result.found) throw new NotFoundError('Jeton QR invalide');
  if (!result.released) {
    const messages = {
      ALREADY_RESOLVED: 'Ce séquestre a déjà été traité',
      EXPIRED: 'Ce QR Code a expiré (validité 15 minutes) — demande au vendeur d\'en générer un nouveau',
      NOT_BUYER: 'Ce QR Code ne correspond pas à une commande que tu as passée',
    };
    throw new AppError(messages[result.reason] || 'Jeton QR invalide', 400, result.reason || 'QR_INVALID');
  }
  return { released: true, amountReleased: result.amount };
}

export async function resolveDispute(holdId, decision, adminId) {
  if (!['refund', 'release'].includes(decision)) {
    throw new ValidationError("decision doit être 'refund' ou 'release'");
  }
  const result = await escrow.resolveDispute(holdId, decision, adminId);
  if (!result.found) throw new NotFoundError('Litige introuvable ou déjà résolu');
  return result;
}

export async function applyCoupon(userId, code) {
  const normalizedCode = code.trim().toUpperCase();
  const coupon = await commerceRepo.findActiveCoupon(normalizedCode);
  if (!coupon) throw new AppError('Code promo invalide ou expiré', 400, 'INVALID_COUPON');

  const cart = await commerceRepo.findActiveCart(userId);
  if (!cart) throw new AppError('Panier vide', 400, 'EMPTY_CART');

  let total = 0;
  for (const item of cart.items || []) {
    const prod = await commerceRepo.findProductPrice(item.product_id);
    if (prod) total += parseFloat(prod.base_price) * item.qty;
  }

  if (total < parseFloat(coupon.min_order_amount)) {
    throw new AppError(`Montant minimum requis: $${coupon.min_order_amount}`, 400, 'MIN_AMOUNT_NOT_MET');
  }

  const discount = coupon.discount_type === 'percentage'
    ? (total * parseFloat(coupon.discount_value)) / 100
    : parseFloat(coupon.discount_value);

  await commerceRepo.applyCouponToCart(cart.id, normalizedCode, discount.toFixed(2));

  return {
    code: normalizedCode,
    discount: discount.toFixed(2),
    discountType: coupon.discount_type,
    discountValue: coupon.discount_value,
    description: coupon.description,
  };
}

export async function listFlashSales() {
  return commerceRepo.findActiveFlashSales();
}

export async function createFlashSale(sellerId, { productId, salePrice, durationHours = 24, stockLimit = 100 }) {
  const product = await commerceRepo.findOwnedProduct(productId, sellerId);
  if (!product) throw new NotFoundError('Produit introuvable');

  const fullProduct = await commerceRepo.findActiveProduct(productId);
  const originalPrice = parseFloat(fullProduct.base_price);
  const discountPercent = Math.round((1 - salePrice / originalPrice) * 100);

  return commerceRepo.createFlashSale(sellerId, {
    productId, originalPrice, salePrice, discountPercent, stockLimit, durationHours,
  });
}

export async function uploadProductImages(productId, sellerId, files) {
  const product = await commerceRepo.findProductImages(productId, sellerId);
  if (!product) throw new ForbiddenError('Produit introuvable ou non autorisé');

  const uploads = await Promise.all(
    files.map((file, i) => uploadProductImageToCloudinary(file.buffer, productId, i))
  );

  const newUrls = uploads.map(u => u.secure_url);
  return commerceRepo.appendProductImages(productId, newUrls);
}

export async function updateProduct(productId, sellerId, data) {
  const updated = await commerceRepo.updateProductFields(productId, sellerId, data);
  if (!updated) throw new NotFoundError('Produit introuvable, non autorisé, ou aucun champ valide à mettre à jour');
  return updated;
}

export async function deleteProduct(productId, sellerId) {
  const deleted = await commerceRepo.softDeleteProduct(productId, sellerId);
  if (!deleted) throw new NotFoundError('Produit introuvable ou non autorisé');
}
