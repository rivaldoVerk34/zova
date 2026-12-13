import { AppError } from '../core/errors/AppError.js';

const ZERO_DECIMAL = new Set(['XOF', 'XAF', 'GNF', 'JPY', 'KRW']);
const INVALID = () => new AppError('Code promo invalide ou expiré', 400, 'INVALID_COUPON');

export function roundForCurrency(amount, currency) {
  return ZERO_DECIMAL.has(currency) ? Math.round(amount) : Math.round(amount * 100) / 100;
}

// Montant de la réduction : plafonné, jamais supérieur au montant éligible
export function computeDiscount(coupon, eligibleSubtotal, currency) {
  const base = Number(eligibleSubtotal);
  if (!Number.isFinite(base) || base <= 0) return 0;

  let discount;
  if (coupon.discount_type === 'percentage') {
    discount = (base * Number(coupon.discount_value)) / 100;
  } else if (coupon.discount_type === 'fixed') {
    if (coupon.currency_code !== currency) {
      throw new AppError('Ce code promo n’est pas valable dans cette devise', 400, 'COUPON_CURRENCY_MISMATCH');
    }
    discount = Number(coupon.discount_value);
  } else {
    throw INVALID();
  }
  if (coupon.max_discount_amount != null) {
    discount = Math.min(discount, Number(coupon.max_discount_amount));
  }
  return roundForCurrency(Math.min(discount, base), currency);
}

// À appeler DANS la transaction de création de commande :
// verrouille le code et applique toutes les règles (dates, quota, limite par personne)
export async function lockAndCheckCoupon(trx, { code, userId, subtotal }) {
  const normalized = String(code || '').trim().toUpperCase();
  const { rows } = await trx.query(
    `SELECT * FROM coupons
      WHERE UPPER(code) = $1 AND is_active = TRUE
        AND valid_from <= NOW() AND (valid_until IS NULL OR valid_until >= NOW())
      FOR UPDATE`,
    [normalized]
  );
  const coupon = rows[0];
  if (!coupon) throw INVALID();
  if (coupon.max_uses !== null && coupon.used_count >= coupon.max_uses) throw INVALID();

  if (coupon.min_order_amount !== null && Number(subtotal) < Number(coupon.min_order_amount)) {
    throw new AppError('Montant minimum non atteint pour ce code', 400, 'MIN_AMOUNT_NOT_MET');
  }
  if (coupon.max_uses_per_user !== null) {
    const { rows: [r] } = await trx.query(
      `SELECT COUNT(*)::int AS n FROM coupon_redemptions
        WHERE coupon_id = $1 AND user_id = $2 AND status = 'applied'`,
      [coupon.id, userId]
    );
    if (r.n >= coupon.max_uses_per_user) throw INVALID();
  }
  if (coupon.first_order_only) {
    const { rows: prior } = await trx.query(
      `SELECT 1 FROM orders WHERE buyer_id = $1 AND status::text NOT IN ('pending', 'cancelled') LIMIT 1`,
      [userId]
    );
    if (prior.length > 0) throw INVALID();
  }
  return coupon;
}

// Enregistre l'utilisation dans la même transaction que la commande
export async function recordRedemption(trx, { coupon, userId, orderId, discount }) {
  await trx.query(`UPDATE coupons SET used_count = used_count + 1 WHERE id = $1`, [coupon.id]);
  await trx.query(
    `INSERT INTO coupon_redemptions (coupon_id, user_id, order_id, discount_amount, funded_by)
     VALUES ($1, $2, $3, $4, $5)`,
    [coupon.id, userId, orderId, discount, coupon.funded_by]
  );
  await trx.query(`UPDATE orders SET coupon_id = $1, coupon_code = $2 WHERE id = $3`,
    [coupon.id, coupon.code, orderId]);
}

// Annulation avant paiement : le code redevient utilisable
export async function releaseCoupon(trx, orderId) {
  const { rows } = await trx.query(
    `UPDATE coupon_redemptions SET status = 'released', released_at = NOW()
      WHERE order_id = $1 AND status = 'applied' RETURNING coupon_id`,
    [orderId]
  );
  if (rows[0]) {
    await trx.query(`UPDATE coupons SET used_count = GREATEST(used_count - 1, 0) WHERE id = $1`, [rows[0].coupon_id]);
  }
}
