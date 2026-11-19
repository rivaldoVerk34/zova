import { db } from '../config/database.js';
import { AppError, ValidationError, NotFoundError } from '../core/errors/AppError.js';

export const SUBSCRIPTION_TIERS = {
  monthly: {
    id: 'monthly',
    name: 'ZOVA VIP Gold Mensuel',
    price: 4990,
    currency: 'XOF',
    durationDays: 30,
    bonusCoins: 50,
    perks: [
      '👑 Badge VIP Gold exclusif sur votre profil & commentaires',
      '⚡ 0% frais de retrait portefeuille (Retraits gratuits sans les 1.5%)',
      '🚀 Boost algorithmique de visibilité des vidéos (+30% reach)',
      '🎁 50 ZOVA Coins offerts immédiatement',
      '🎥 Entrée VIP spectaculaire dans les lives',
    ],
  },
  annual: {
    id: 'annual',
    name: 'ZOVA VIP Gold Annuel (2 mois offerts)',
    price: 49900,
    currency: 'XOF',
    durationDays: 365,
    bonusCoins: 600,
    perks: [
      '👑 Tous les avantages VIP Gold pendant 1 an',
      '🔥 2 mois offerts (Économie de 10 000 FCFA)',
      '⚡ 0% frais de retrait portefeuille toute l\'année',
      '🎁 600 ZOVA Coins offerts immédiatement',
      '🛍️ Badge Vendeur Recommandé pour votre boutique',
    ],
  },
};

/**
 * Récupère les offres d'abonnement disponibles.
 */
export function getSubscriptionTiers() {
  return Object.values(SUBSCRIPTION_TIERS);
}

/**
 * Récupère le statut d'abonnement actif de l'utilisateur.
 */
export async function getUserSubscription(userId) {
  const { rows } = await db.query(
    `SELECT s.*, u.is_premium, u.premium_until
     FROM users u
     LEFT JOIN subscriptions s ON s.user_id = u.id AND s.status = 'active'
     WHERE u.id = $1`,
    [userId]
  );
  const row = rows[0];
  const isPremiumActive = Boolean(
    row?.is_premium && row?.premium_until && new Date(row.premium_until) > new Date()
  );

  return {
    is_premium: isPremiumActive,
    premium_until: row?.premium_until || null,
    subscription: isPremiumActive ? row : null,
  };
}

/**
 * Souscrit au pass VIP avec le solde du portefeuille fiat (XOF).
 * Transaction atomique : vérification du solde, déduction, activation de l'abonnement,
 * attribution des coins bonus et enregistrement du revenu plateforme.
 */
export async function subscribeWithWallet(userId, tierKey = 'monthly') {
  const tier = SUBSCRIPTION_TIERS[tierKey];
  if (!tier) throw new ValidationError('Offre d\'abonnement invalide (monthly ou annual)');

  return await db.transaction(async (trx) => {
    // 1. Vérifier le solde disponible dans wallet_balances (XOF)
    const walletRes = await trx.query(
      `SELECT balance FROM wallet_balances WHERE user_id = $1 AND currency = 'XOF' FOR UPDATE`,
      [userId]
    );
    const currentBalance = parseFloat(walletRes.rows[0]?.balance || 0);

    if (currentBalance < tier.price) {
      throw new AppError(
        `Solde insuffisant (${currentBalance} FCFA disponible, ${tier.price} FCFA requis). Veuillez recharger votre portefeuille.`,
        400,
        'INSUFFICIENT_FUNDS'
      );
    }

    // 2. Déduire le montant du portefeuille
    await trx.query(
      `UPDATE wallet_balances
       SET balance = balance - $1, updated_at = NOW()
       WHERE user_id = $2 AND currency = 'XOF'`,
      [tier.price, userId]
    );

    // 3. Calculer la nouvelle date d'expiration
    const userRes = await trx.query(`SELECT premium_until FROM users WHERE id = $1`, [userId]);
    const currentUntil = userRes.rows[0]?.premium_until ? new Date(userRes.rows[0].premium_until) : new Date();
    const baseDate = currentUntil > new Date() ? currentUntil : new Date();
    const newUntil = new Date(baseDate.getTime() + tier.durationDays * 24 * 3600 * 1000);

    // 4. Mettre à jour users
    await trx.query(
      `UPDATE users
       SET is_premium = TRUE, premium_until = $1, updated_at = NOW()
       WHERE id = $2`,
      [newUntil, userId]
    );

    // 5. UPSERT dans subscriptions
    await trx.query(
      `INSERT INTO subscriptions
         (user_id, tier, status, current_period_start, current_period_end, auto_renew, payment_method, amount_paid, currency, updated_at)
       VALUES ($1, $2, 'active', NOW(), $3, TRUE, 'wallet', $4, 'XOF', NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET tier = EXCLUDED.tier,
           status = 'active',
           current_period_end = EXCLUDED.current_period_end,
           auto_renew = TRUE,
           payment_method = 'wallet',
           amount_paid = EXCLUDED.amount_paid,
           updated_at = NOW()`,
      [userId, tier.id, newUntil, tier.price]
    );

    // 6. Créditer les coins bonus
    await trx.query(
      `INSERT INTO coin_balances (user_id, balance, total_purchased, total_spent, updated_at)
       VALUES ($1, $2, 0, 0, NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET balance = coin_balances.balance + EXCLUDED.balance, updated_at = NOW()`,
      [userId, tier.bonusCoins]
    );

    // 7. Enregistrer la transaction pour l'audit
    const txnRef = `SUB-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
    await trx.query(
      `INSERT INTO transactions (user_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, 'subscription', $3, 'XOF', 'completed', 'wallet')`,
      [userId, txnRef, tier.price]
    );

    // 8. Enregistrer le revenu plateforme
    await trx.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount, currency, metadata)
       VALUES ('subscription_vip', $1, $2, 'XOF', $3)`,
      [userId, tier.price, JSON.stringify({ tier: tier.id, durationDays: tier.durationDays })]
    );

    // 9. Notification de bienvenue VIP
    await trx.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $1, 'system', $1, 'subscription', 'Bienvenue dans le Club VIP ZOVA Gold 👑', $2)`,
      [userId, `Votre abonnement ${tier.name} est actif jusqu'au ${newUntil.toLocaleDateString()}. Profitez de 0% frais de retrait et de vos ${tier.bonusCoins} coins offerts !`]
    );

    return {
      success: true,
      tier: tier.id,
      premium_until: newUntil,
      bonus_coins: tier.bonusCoins,
      message: `🎉 Félicitations ! Votre pass VIP Gold est activé jusqu'au ${newUntil.toLocaleDateString()} !`,
    };
  });
}

/**
 * Annule le renouvellement automatique (reste actif jusqu'à expiration).
 */
export async function cancelAutoRenew(userId) {
  const { rowCount } = await db.query(
    `UPDATE subscriptions SET auto_renew = FALSE, updated_at = NOW() WHERE user_id = $1 AND status = 'active'`,
    [userId]
  );
  if (!rowCount) throw new NotFoundError('Aucun abonnement actif trouvé');
  return { success: true, message: 'Le renouvellement automatique a été désactivé.' };
}

