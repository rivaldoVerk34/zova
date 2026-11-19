import { db } from '../config/database.js';
import { AppError, ValidationError, NotFoundError } from '../core/errors/AppError.js';

export const PROMOTE_PACKAGES = [
  {
    id: 'starter',
    name: 'Starter Visibilité 🚀',
    budget: 2000,
    currency: 'XOF',
    targetViews: 2500,
    estimatedReach: '2 500 - 3 500 personnes',
    perks: ['Affichage prioritaire dans le feed', 'Tag sponsorisé discret', 'Statistiques de vues en direct'],
  },
  {
    id: 'booster',
    name: 'Booster Commercial 🛍️',
    budget: 5000,
    currency: 'XOF',
    targetViews: 7000,
    estimatedReach: '7 000 - 10 000 personnes',
    badge: 'POPULAIRE 🔥',
    perks: ['Diffusion ciblée par pays', 'Mise en avant des produits attachés', 'Rapport de conversion'],
  },
  {
    id: 'viral',
    name: 'Super Viralité 🌟',
    budget: 10000,
    currency: 'XOF',
    targetViews: 15000,
    estimatedReach: '15 000 - 25 000 personnes',
    badge: 'MAX VUES ⚡',
    perks: ['Diffusion maximale en tête de fil', 'Visibilité boutique garantie', 'Support prioritaire'],
  },
];

/**
 * Récupère les packs de promotion disponibles.
 */
export function getPromotionPackages() {
  return PROMOTE_PACKAGES;
}

/**
 * Lance une campagne de promotion vidéo (ZOVA Promote).
 * Déduction atomique du solde portefeuille, enregistrement du revenu plateforme à 100% marge.
 */
export async function createPromotion(userId, { videoId, packageId, customBudget }) {
  let budget = 0;
  let targetViews = 0;

  if (packageId) {
    const pkg = PROMOTE_PACKAGES.find((p) => p.id === packageId);
    if (!pkg) throw new ValidationError('Pack de promotion invalide');
    budget = pkg.budget;
    targetViews = pkg.targetViews;
  } else if (customBudget) {
    budget = parseFloat(customBudget);
    if (isNaN(budget) || budget < 1000) {
      throw new ValidationError('Le budget minimum de sponsorisation est de 1 000 FCFA');
    }
    targetViews = Math.round(budget * 1.4); // Ratio ~1.4 vue par FCFA
  } else {
    throw new ValidationError('Veuillez sélectionner un pack ou un budget personnalisé');
  }

  return await db.transaction(async (trx) => {
    // 1. Vérifier que la vidéo existe, est active et appartient bien au créateur
    const videoRes = await trx.query(
      `SELECT id, title, creator_id, visibility, status FROM videos WHERE id = $1`,
      [videoId]
    );
    const video = videoRes.rows[0];
    if (!video) throw new NotFoundError('Vidéo introuvable');
    if (video.creator_id !== userId) {
      throw new AppError('Vous ne pouvez sponsoriser que vos propres vidéos', 403, 'FORBIDDEN');
    }
    if (video.visibility !== 'public' || video.status !== 'active') {
      throw new AppError('La vidéo doit être publique et active pour être sponsorisée', 400, 'INVALID_VIDEO_STATUS');
    }

    // 2. Vérifier que le solde fiat (XOF) dans wallet_balances est suffisant
    const walletRes = await trx.query(
      `SELECT balance FROM wallet_balances WHERE user_id = $1 AND currency = 'XOF' FOR UPDATE`,
      [userId]
    );
    const balance = parseFloat(walletRes.rows[0]?.balance || 0);

    if (balance < budget) {
      throw new AppError(
        `Solde insuffisant (${balance} FCFA disponible, ${budget} FCFA requis). Veuillez recharger votre portefeuille.`,
        400,
        'INSUFFICIENT_FUNDS'
      );
    }

    // 3. Déduire le budget du portefeuille
    await trx.query(
      `UPDATE wallet_balances
       SET balance = balance - $1, updated_at = NOW()
       WHERE user_id = $2 AND currency = 'XOF'`,
      [budget, userId]
    );

    // 4. Créer la campagne de promotion dans video_promotions
    const promoRes = await trx.query(
      `INSERT INTO video_promotions
         (video_id, user_id, budget, currency, target_views, delivered_views, status, created_at)
       VALUES ($1, $2, $3, 'XOF', $4, 0, 'active', NOW())
       RETURNING id, video_id, budget, target_views, delivered_views, status, created_at`,
      [videoId, userId, budget, targetViews]
    );
    const promotion = promoRes.rows[0];

    // 5. Enregistrer la transaction pour l'audit comptable
    const ref = `PROMOTE-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
    await trx.query(
      `INSERT INTO transactions
         (user_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, 'purchase', $3, 'XOF', 'completed', 'zova_promote')`,
      [userId, ref, budget]
    );

    // 6. Enregistrer le revenu plateforme (100% marge brute pour le fondateur !)
    await trx.query(
      `INSERT INTO platform_revenues
         (source_type, source_id, amount, currency, metadata)
       VALUES ('video_promotion', $1, $2, 'XOF', $3)`,
      [promotion.id, budget, JSON.stringify({ videoId, targetViews, packageId: packageId || 'custom' })]
    );

    // 7. Notification au créateur
    await trx.query(
      `INSERT INTO notifications
         (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $1, 'system', $2, 'video', 'Campagne ZOVA Promote Active 🚀', $3)`,
      [userId, videoId, `Votre vidéo bénéficie de ${targetViews.toLocaleString()} vues sponsorisées ciblées !`]
    );

    return {
      success: true,
      promotion,
      message: `🎉 Campagne lancée avec succès ! ${targetViews.toLocaleString()} vues garanties.`,
    };
  });
}

/**
 * Récupère les campagnes de promotion actives ou passées d'un créateur.
 */
export async function getUserPromotions(userId) {
  const { rows } = await db.query(
    `SELECT vp.*, v.title, v.thumbnail_url, v.views_count
     FROM video_promotions vp
     JOIN videos v ON v.id = vp.video_id
     WHERE vp.user_id = $1
     ORDER BY vp.created_at DESC`,
    [userId]
  );
  return rows;
}

/**
 * Récupère une sélection de vidéos actuellement sponsorisées pour injection dans le feed.
 */
export async function getActivePromotedVideoIds(limit = 3) {
  const { rows } = await db.query(
    `SELECT id, video_id, target_views, delivered_views
     FROM video_promotions
     WHERE status = 'active' AND delivered_views < target_views
     ORDER BY RANDOM()
     LIMIT $1`,
    [limit]
  );
  return rows;
}

/**
 * Incrémente le compteur de vues délivrées d'une vidéo sponsorisée.
 */
export async function trackPromotedView(promotionId) {
  await db.query(
    `UPDATE video_promotions
     SET delivered_views = delivered_views + 1,
         status = CASE WHEN delivered_views + 1 >= target_views THEN 'completed' ELSE 'active' END,
         completed_at = CASE WHEN delivered_views + 1 >= target_views THEN NOW() ELSE NULL END
     WHERE id = $1`,
    [promotionId]
  );
}

