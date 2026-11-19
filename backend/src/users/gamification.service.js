import { db } from '../config/database.js';

/**
 * Récupère le statut de gamification de l'utilisateur (streak, solde, éligibilité).
 */
export async function getGamificationStatus(userId) {
  const today = new Date().toISOString().split('T')[0];

  const streakRes = await db.query(
    `SELECT current_streak, max_streak, last_claim_date 
     FROM user_streaks WHERE user_id = $1`,
    [userId]
  );

  const balanceRes = await db.query(
    `SELECT balance FROM coin_balances WHERE user_id = $1`,
    [userId]
  );

  const streak = streakRes.rows[0] || { current_streak: 0, max_streak: 0, last_claim_date: null };
  const balance = balanceRes.rows[0] ? parseInt(balanceRes.rows[0].balance, 10) : 0;

  const lastClaim = streak.last_claim_date ? new Date(streak.last_claim_date).toISOString().split('T')[0] : null;
  const canClaimToday = lastClaim !== today;

  return {
    current_streak: streak.current_streak,
    max_streak: streak.max_streak,
    last_claim_date: lastClaim,
    can_claim_today: canClaimToday,
    coin_balance: balance,
  };
}

/**
 * Réclame la récompense quotidienne (Daily Streak) avec transaction atomique.
 */
export async function claimDailyReward(userId) {
  const todayStr = new Date().toISOString().split('T')[0];
  const today = new Date(todayStr);

  return await db.transaction(async (client) => {
    const streakRes = await client.query(
      `SELECT current_streak, max_streak, last_claim_date 
       FROM user_streaks WHERE user_id = $1 FOR UPDATE`,
      [userId]
    );

    const existing = streakRes.rows[0];

    if (existing && existing.last_claim_date) {
      const lastDateStr = new Date(existing.last_claim_date).toISOString().split('T')[0];
      if (lastDateStr === todayStr) {
        return {
          success: false,
          already_claimed: true,
          message: 'Vous avez déjà réclamé votre récompense quotidienne aujourd’hui !',
        };
      }
    }

    let currentStreak = 1;
    let maxStreak = 1;

    if (existing && existing.last_claim_date) {
      const lastDate = new Date(existing.last_claim_date);
      const diffDays = Math.round((today.getTime() - lastDate.getTime()) / (1000 * 3600 * 24));

      if (diffDays === 1) {
        currentStreak = existing.current_streak + 1;
      } else {
        currentStreak = 1;
      }
      maxStreak = Math.max(currentStreak, existing.max_streak || 1);
    }

    const coinsToAward = Math.min(10 * currentStreak, 100);

    // 1. Mise à jour de la table des streaks
    await client.query(
      `INSERT INTO user_streaks (user_id, current_streak, max_streak, last_claim_date, updated_at)
       VALUES ($1, $2, $3, $4, NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET current_streak = EXCLUDED.current_streak,
           max_streak = EXCLUDED.max_streak,
           last_claim_date = EXCLUDED.last_claim_date,
           updated_at = NOW()`,
      [userId, currentStreak, maxStreak, todayStr]
    );

    // 2. Journalisation
    await client.query(
      `INSERT INTO daily_reward_logs (user_id, streak_count, coins_awarded, claimed_at)
       VALUES ($1, $2, $3, NOW())`,
      [userId, currentStreak, coinsToAward]
    );

    // 3. Crédit du solde ZOVA Coins (UPSERT)
    const balRes = await client.query(
      `INSERT INTO coin_balances (user_id, balance, total_purchased, total_spent, updated_at)
       VALUES ($1, $2, 0, 0, NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET balance = coin_balances.balance + EXCLUDED.balance, updated_at = NOW()
       RETURNING balance`,
      [userId, coinsToAward]
    );

    return {
      success: true,
      already_claimed: false,
      current_streak: currentStreak,
      coins_awarded: coinsToAward,
      new_balance: parseInt(balRes.rows[0].balance, 10),
      message: `🎉 Bravo ! Vous avez obtenu ${coinsToAward} ZOVA Coins pour votre série de ${currentStreak} jour(s) !`,
    };
  });
}

/**
 * Tourne la Roue de la Fortune ZOVA (Spin & Win) avec tirage pondéré.
 * Anti-abus : 1 spin par jour maximum (vérification atomique via FOR UPDATE).
 */
export async function spinWheel(userId) {
  const todayStr = new Date().toISOString().split('T')[0]; // ex. "2026-11-11"

  return await db.transaction(async (client) => {
    // 0. Vérification anti-abus : 1 spin / jour / compte (verrou FOR UPDATE)
    const lastSpinRes = await client.query(
      `SELECT spun_at FROM wheel_spins
       WHERE user_id = $1
         AND spun_at >= $2::date
         AND spun_at <  $2::date + INTERVAL '1 day'
       LIMIT 1 FOR UPDATE SKIP LOCKED`,
      [userId, todayStr]
    );
    if (lastSpinRes.rows.length > 0) {
      return {
        success: false,
        already_spun: true,
        message: "🎡 Tu as déjà tourné la roue aujourd'hui ! Reviens demain.",
      };
    }

    // Tirage au sort pondéré (probabilités fixes, non manipulables côté client)
    const rand = Math.random() * 100;
    const prizeType = 'coins';
    let prizeAmount;
    if      (rand < 50) prizeAmount = 5;    // 50 % de chance
    else if (rand < 80) prizeAmount = 10;   // 30 %
    else if (rand < 92) prizeAmount = 25;   // 12 %
    else if (rand < 98) prizeAmount = 50;   //  6 %
    else                prizeAmount = 100;  //  2 % — Jackpot

    // 1. Enregistrer le spin (bloque tout second spin le même jour)
    await client.query(
      `INSERT INTO wheel_spins (user_id, prize_type, prize_amount, spun_at)
       VALUES ($1, $2, $3, NOW())`,
      [userId, prizeType, prizeAmount]
    );

    // 2. Créditer les jetons ZOVA Coins
    const balRes = await client.query(
      `INSERT INTO coin_balances (user_id, balance, total_purchased, total_spent, updated_at)
       VALUES ($1, $2, 0, 0, NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET balance = coin_balances.balance + EXCLUDED.balance, updated_at = NOW()
       RETURNING balance`,
      [userId, prizeAmount]
    );

    // 3. Notification
    await client.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $1, 'system', $1, 'user', 'Roue de la Fortune 🎡', $2)`,
      [userId, prizeAmount === 100
        ? `🔥 JACKPOT ! Tu as gagné ${prizeAmount} ZOVA Coins !`
        : `Tu as gagné ${prizeAmount} ZOVA Coins sur la Roue de la Fortune !`]
    );

    return {
      success: true,
      already_spun: false,
      prize_type: prizeType,
      prize_amount: prizeAmount,
      new_balance: parseInt(balRes.rows[0].balance, 10),
      message: prizeAmount === 100
        ? `🔥 JACKPOT ! Tu as gagné ${prizeAmount} ZOVA Coins sur la Roue de la Fortune !`
        : `🎡 Félicitations ! Tu as gagné ${prizeAmount} ZOVA Coins !`,
    };
  });
}
