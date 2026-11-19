import { db } from '../config/database.js';
import { AppError, ValidationError } from '../core/errors/AppError.js';

const MAX_DAILY_REWARD_COINS = 50; // Plafond journalier : 10 vidéos x 5 coins max
const MIN_COOLDOWN_SECONDS   = 15; // Anti-bot : délai minimum entre deux vidéos complétées

/**
 * Attribue 5 ZOVA Coins à l'utilisateur lorsqu'il visionne une vidéo à plus de 80%.
 * Sécurisé contre les robots, le multi-clic rapide et la fraude aux pièces.
 */
export async function rewardWatchCoins(userId, videoId, watchPct) {
  if (!videoId) throw new ValidationError('video_id est requis');
  if (typeof watchPct !== 'number' || watchPct < 80) {
    throw new ValidationError('Le temps de visionnage doit dépasser 80% pour obtenir la récompense');
  }

  return await db.transaction(async (client) => {
    // 1. Vérifier que la vidéo existe réellement et est active
    const videoCheck = await client.query(
      `SELECT id, duration_seconds FROM videos WHERE id = $1 AND visibility = 'public' AND deleted_at IS NULL`,
      [videoId]
    );
    if (videoCheck.rows.length === 0) {
      throw new ValidationError('Vidéo introuvable ou non éligible aux récompenses');
    }

    // 2. Anti-bot speed check : vérifier la date de la dernière récompense de l'utilisateur
    const lastRewardRes = await client.query(
      `SELECT created_at FROM watch_reward_logs 
       WHERE user_id = $1 
       ORDER BY created_at DESC LIMIT 1`,
      [userId]
    );
    if (lastRewardRes.rows.length > 0) {
      const lastRewardTime = new Date(lastRewardRes.rows[0].created_at).getTime();
      const elapsedSeconds = (Date.now() - lastRewardTime) / 1000;
      if (elapsedSeconds < MIN_COOLDOWN_SECONDS) {
        throw new ValidationError('Visionnage trop rapide ! Regardez la vidéo normalement avant de réclamer.');
      }
    }

    // 3. Plafond journalier anti-abus (50 coins max / jour)
    const dailyTotalRes = await client.query(
      `SELECT COALESCE(SUM(coins_awarded), 0) AS daily_total 
       FROM watch_reward_logs 
       WHERE user_id = $1 AND created_at >= CURRENT_DATE`,
      [userId]
    );
    const dailyTotal = parseInt(dailyTotalRes.rows[0].daily_total, 10);
    if (dailyTotal >= MAX_DAILY_REWARD_COINS) {
      return {
        already_rewarded: true,
        coins_awarded: 0,
        message: 'Plafond journalier atteint (50 Coins max / jour). Revenez demain pour plus de récompenses !',
      };
    }

    // 4. Vérifier si l'utilisateur a déjà reçu sa récompense pour cette vidéo
    const existing = await client.query(
      `SELECT id FROM watch_reward_logs WHERE user_id = $1 AND video_id = $2`,
      [userId, videoId]
    );

    if (existing.rows.length > 0) {
      return {
        already_rewarded: true,
        coins_awarded: 0,
        message: 'Récompense déjà obtenue pour cette vidéo',
      };
    }

    const coinsToAward = 5;

    // 5. Insérer le log de récompense
    await client.query(
      `INSERT INTO watch_reward_logs (user_id, video_id, coins_awarded, watch_pct)
       VALUES ($1, $2, $3, $4)`,
      [userId, videoId, coinsToAward, watchPct]
    );

    // 6. Créditer le solde de pièces de l'utilisateur (UPSERT)
    const updateRes = await client.query(
      `INSERT INTO coin_balances (user_id, balance, total_purchased, total_spent, updated_at)
       VALUES ($1, $2, 0, 0, NOW())
       ON CONFLICT (user_id) DO UPDATE 
       SET balance = coin_balances.balance + EXCLUDED.balance, updated_at = NOW()
       RETURNING balance`,
      [userId, coinsToAward]
    );

    const newBalance = updateRes.rows[0].balance;

    return {
      already_rewarded: false,
      coins_awarded: coinsToAward,
      new_balance: newBalance,
      message: `🎉 Bravo ! Vous avez gagné ${coinsToAward} ZOVA Coins en regardant cette vidéo !`,
    };
  });
}
