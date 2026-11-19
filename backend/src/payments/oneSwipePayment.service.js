import { db } from '../config/database.js';
import { AppError, NotFoundError, ValidationError } from '../core/errors/AppError.js';

/**
 * Traite un achat "One-Swipe" instantané sans quitter la vidéo/stream.
 */
export async function executeOneSwipeCheckout(userId, { productId, variantId, quantity = 1, useCoins = true }) {
  if (!productId) throw new ValidationError('product_id est requis');

  return await db.transaction(async (client) => {
    // 1. Récupérer le produit et le vendeur
    const prodRes = await client.query(
      `SELECT id, seller_id, title, base_price, currency_code, images, is_active, seller_id
       FROM products WHERE id = $1 AND deleted_at IS NULL`,
      [productId]
    );

    if (prodRes.rows.length === 0) throw new NotFoundError('Produit introuvable');
    const product = prodRes.rows[0];

    if (!product.is_active) throw new ValidationError('Ce produit n\'est plus disponible');

    let unitPrice = parseFloat(product.base_price);
    let variantSnapshot = null;

    // 2. Si déclinaison spécifiée, vérifier le stock
    if (variantId) {
      const varRes = await client.query(
        `SELECT id, title, price_override, stock_quantity, attributes 
         FROM product_variants WHERE id = $1 AND product_id = $2 AND is_available = TRUE`,
        [variantId, productId]
      );

      if (varRes.rows.length === 0) throw new NotFoundError('Variante de produit indisponible');
      const variant = varRes.rows[0];

      if (variant.stock_quantity < quantity) {
        throw new ValidationError('Stock insuffisant pour cet achat instantané');
      }

      if (variant.price_override) unitPrice = parseFloat(variant.price_override);
      variantSnapshot = variant;

      // Décrémenter le stock
      await client.query(
        `UPDATE product_variants SET stock_quantity = stock_quantity - $1 WHERE id = $2`,
        [quantity, variantId]
      );
    }

    const subtotal = unitPrice * quantity;
    let discountAmount = 0;

    // 3. Appliquer les ZOVA Coins du solde utilisateur si désiré
    if (useCoins) {
      const coinRes = await client.query(
        `SELECT balance FROM coin_balances WHERE user_id = $1 FOR UPDATE`,
        [userId]
      );

      if (coinRes.rows.length > 0 && coinRes.rows[0].balance > 0) {
        const userCoins = coinRes.rows[0].balance;
        // 100 coins = 1.00$ de rabais
        const maxCoinDiscount = userCoins / 100.0;
        const actualDiscount = Math.min(maxCoinDiscount, subtotal * 0.5); // max 50% de rabais par coins
        const coinsDeducted = Math.floor(actualDiscount * 100);

        if (coinsDeducted > 0) {
          discountAmount = actualDiscount;
          await client.query(
            `UPDATE coin_balances SET balance = balance - $1, total_spent = total_spent + $1, updated_at = NOW() WHERE user_id = $2`,
            [coinsDeducted, userId]
          );
        }
      }
    }

    const totalAmount = Math.max(0, subtotal - discountAmount);

    // 4. Récupérer l'adresse de livraison par défaut
    const addrRes = await client.query(
      `SELECT id, full_name, address_line1, city, country_code 
       FROM user_addresses WHERE user_id = $1 ORDER BY is_default DESC LIMIT 1`,
      [userId]
    );

    const defaultAddress = addrRes.rows[0] || null;

    // 5. Créer la commande atomique
    const orderRes = await client.query(
      `INSERT INTO orders 
       (buyer_id, seller_id, order_number, status, subtotal, discount_amount, total_amount, currency_code, shipping_address_id)
       VALUES ($1, $2, 'ZV-SWIPE-' || UPPER(SUBSTRING(MD5(RANDOM()::TEXT) FROM 1 FOR 6)), 'paid', $3, $4, $5, $6, $7)
       RETURNING id, order_number, created_at`,
      [userId, product.seller_id, subtotal, discountAmount, totalAmount, product.currency_code, defaultAddress?.id || null]
    );

    const order = orderRes.rows[0];

    // 6. Insérer l'item de commande
    const imageSnap = Array.isArray(product.images) && product.images.length > 0 ? product.images[0] : null;
    await client.query(
      `INSERT INTO order_items 
       (order_id, product_id, variant_id, quantity, unit_price, total_price, product_snapshot)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [order.id, productId, variantId || null, quantity, unitPrice, totalAmount, JSON.stringify({ title: product.title, image: imageSnap, variant: variantSnapshot })]
    );

    // 7. Enregistrer la transaction
    const txnRef = 'SWIPE-' + Date.now();
    await client.query(
      `INSERT INTO transactions 
       (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'purchase', $4, $5, 'completed', 'one_swipe_express')`,
      [userId, order.id, txnRef, totalAmount, product.currency_code]
    );

    return {
      order_id: order.id,
      order_number: order.order_number,
      total_amount: totalAmount,
      currency: product.currency_code,
      discount_applied: discountAmount,
      status: 'paid',
      message: 'Achat instantané One-Swipe validé avec succès !',
    };
  });
}
