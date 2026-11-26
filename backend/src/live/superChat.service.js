import { db } from '../config/database.js';
import { ValidationError } from '../core/errors/AppError.js';

const COIN_VALUE_FCFA = 10; // 1 ZOVA Coin = 10 FCFA
const PLATFORM_SHARE = 0.30;
const HOST_SHARE = 0.70;

export async function sendSuperChat(senderId, liveId, { message, coinAmount }) {
  if (!message?.trim()) throw new ValidationError('Message requis');
  if (!coinAmount || coinAmount < 10) throw new ValidationError('Minimum 10 coins pour un Super-Chat');

  const totalFcfa = coinAmount * COIN_VALUE_FCFA;
  const platformShare = +(totalFcfa * PLATFORM_SHARE).toFixed(2);
  const hostShare = +(totalFcfa * HOST_SHARE).toFixed(2);

  return db.transaction(async (client) => {
    // Vérifier que le live est actif
    const live = await client.query(
      `SELECT id, host_id FROM live_sessions WHERE id=$1 AND ended_at IS NULL FOR UPDATE`,
      [liveId]
    );
    if (live.rows.length === 0) throw new ValidationError('Live introuvable ou terminé');
    const hostId = live.rows[0].host_id;

    // Débiter les coins de l'expéditeur
    const coinDebit = await client.query(
      `UPDATE coin_balances SET balance = balance - $1, total_spent = total_spent + $1, updated_at=NOW()
       WHERE user_id = $2 AND balance >= $1
       RETURNING balance`,
      [coinAmount, senderId]
    );
    if (coinDebit.rows.length === 0) throw new ValidationError('Coins insuffisants pour le Super-Chat');

    // Créditer le host (70%)
    await client.query(
      `INSERT INTO coin_balances (user_id, balance, total_purchased, total_spent, updated_at)
       VALUES ($1, $2, 0, 0, NOW())
       ON CONFLICT (user_id) DO UPDATE SET balance = coin_balances.balance + $2, updated_at=NOW()`,
      [hostId, Math.floor(coinAmount * HOST_SHARE)]
    );

    // Enregistrer le super chat
    const sc = await client.query(
      `INSERT INTO live_super_chats (live_id, sender_id, host_id, message, coin_amount, platform_share, host_share)
       VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
      [liveId, senderId, hostId, message.trim(), coinAmount, platformShare, hostShare]
    );

    // Revenus plateforme
    await client.query(
      `INSERT INTO platform_revenues (source_type, source_id, amount_fcfa, description)
       VALUES ('super_chat', $1, $2, 'Super-Chat 30% plateforme')`,
      [sc.rows[0].id, platformShare]
    );

    return {
      super_chat_id: sc.rows[0].id,
      message: message.trim(),
      coins_spent: coinAmount,
      host_earned_coins: Math.floor(coinAmount * HOST_SHARE),
      remaining_balance: coinDebit.rows[0].balance,
    };
  });
}

export async function getRecentSuperChats(liveId) {
  const res = await db.query(
    `SELECT sc.id, sc.message, sc.coin_amount, sc.created_at,
            u.username, u.avatar_url
     FROM live_super_chats sc
     JOIN users u ON u.id = sc.sender_id
     WHERE sc.live_id = $1
     ORDER BY sc.created_at DESC
     LIMIT 10`,
    [liveId]
  );
  return res.rows;
}
