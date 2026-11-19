import * as commerceService from './commerce.service.js';
import { ok, created } from '../core/http/respond.js';

export async function listCategories(req, res, next) {
  try {
    ok(res, await commerceService.listCategories());
  } catch (err) { next(err); }
}

export async function listProducts(req, res, next) {
  try {
    const result = await commerceService.listProducts(req.query);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function getProduct(req, res, next) {
  try {
    ok(res, await commerceService.getProduct(req.params.id));
  } catch (err) { next(err); }
}

export async function createProduct(req, res, next) {
  try {
    created(res, await commerceService.createProduct(req.user.id, req.body));
  } catch (err) { next(err); }
}

export async function createVariant(req, res, next) {
  try {
    created(res, await commerceService.createVariant(req.params.id, req.user.id, req.body));
  } catch (err) { next(err); }
}

export async function submitReview(req, res, next) {
  try {
    const { rating, title, body } = req.body;
    created(res, await commerceService.submitReview(req.params.id, req.user.id, { rating, title, body }));
  } catch (err) { next(err); }
}

export async function getCart(req, res, next) {
  try {
    ok(res, await commerceService.getMyCart(req.user.id));
  } catch (err) { next(err); }
}

export async function addToCart(req, res, next) {
  try {
    const result = await commerceService.addToCart(req.user.id, req.body);
    res.json({ success: true, message: 'Produit ajouté au panier', data: { items_count: result.itemsCount } });
  } catch (err) { next(err); }
}

export async function removeFromCart(req, res, next) {
  try {
    await commerceService.removeFromCart(req.user.id, req.params.productId);
    res.json({ success: true, message: 'Produit retiré du panier' });
  } catch (err) { next(err); }
}

export async function applyCoupon(req, res, next) {
  try {
    ok(res, await commerceService.applyCoupon(req.user.id, req.body.code));
  } catch (err) { next(err); }
}

export async function createOrder(req, res, next) {
  try {
    const orders = await commerceService.createOrder(req.user.id, req.body);
    res.status(201).json({
      success: true,
      data: { orders, order: orders[0] },
      message: orders.length > 1
        ? `${orders.length} commandes créées (une par vendeur). Procède au paiement.`
        : 'Commande créée. Procède au paiement.',
    });
  } catch (err) { next(err); }
}

export async function listMyOrders(req, res, next) {
  try {
    const page  = parseInt(req.query.page  || 1);
    const limit = parseInt(req.query.limit || 10);
    const data  = await commerceService.listMyOrders(req.user.id, page, limit);
    res.json({ success: true, data, page, limit });
  } catch (err) { next(err); }
}

export async function getOrder(req, res, next) {
  try {
    ok(res, await commerceService.getOrder(req.params.id, req.user.id));
  } catch (err) { next(err); }
}

export async function cancelOrder(req, res, next) {
  try {
    ok(res, await commerceService.cancelOrder(req.params.id, req.user.id));
  } catch (err) { next(err); }
}

export async function confirmReceipt(req, res, next) {
  try {
    ok(res, await commerceService.confirmReceipt(req.params.id, req.user.id));
  } catch (err) { next(err); }
}

export async function fileDispute(req, res, next) {
  try {
    ok(res, await commerceService.fileDispute(req.params.id, req.user.id, req.body.reason));
  } catch (err) { next(err); }
}

export async function listDisputes(req, res, next) {
  try {
    ok(res, await commerceService.listDisputes());
  } catch (err) { next(err); }
}

export async function resolveDispute(req, res, next) {
  try {
    ok(res, await commerceService.resolveDispute(req.params.holdId, req.body.decision, req.user.id));
  } catch (err) { next(err); }
}

export async function generateEscrowQr(req, res, next) {
  try {
    ok(res, await commerceService.generateEscrowQr(req.body.escrowId, req.user.id));
  } catch (err) { next(err); }
}

export async function verifyEscrowQrScan(req, res, next) {
  try {
    ok(res, await commerceService.verifyEscrowQrScan(req.body.qrToken, req.user.id));
  } catch (err) { next(err); }
}

export async function listFlashSales(req, res, next) {
  try {
    ok(res, await commerceService.listFlashSales());
  } catch (err) { next(err); }
}

export async function createFlashSale(req, res, next) {
  try {
    ok(res, await commerceService.createFlashSale(req.user.id, req.body));
  } catch (err) { next(err); }
}

export async function updateCartItem(req, res, next) {
  try {
    const { productId, variantId, qty } = req.body;
    const result = await commerceService.updateCartItemQuantity(req.user.id, productId, variantId, qty);
    res.json({ success: true, message: 'Quantité mise à jour', data: { items_count: result.itemsCount } });
  } catch (err) { next(err); }
}

export async function clearCart(req, res, next) {
  try {
    await commerceService.clearCart(req.user.id);
    res.json({ success: true, message: 'Panier vidé' });
  } catch (err) { next(err); }
}

export async function uploadImages(req, res, next) {
  try {
    if (!req.files || req.files.length === 0) {
      return res.status(400).json({ success: false, error: { message: 'Aucune image fournie', code: 'NO_FILES' } });
    }
    const images = await commerceService.uploadProductImages(req.params.id, req.user.id, req.files);
    res.json({ success: true, data: images });
  } catch (err) { next(err); }
}

export async function updateProduct(req, res, next) {
  try {
    const updated = await commerceService.updateProduct(req.params.id, req.user.id, req.body);
    res.json({ success: true, data: updated });
  } catch (err) { next(err); }
}

export async function deleteProduct(req, res, next) {
  try {
    await commerceService.deleteProduct(req.params.id, req.user.id);
    res.json({ success: true, message: 'Produit supprimé' });
  } catch (err) { next(err); }
}
