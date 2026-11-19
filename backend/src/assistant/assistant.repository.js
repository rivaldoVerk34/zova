import { db } from '../config/database.js';

export const ASSISTANT_ID = '004b718f-3faa-4150-84a0-1290b7b43a16';

export async function findConversation(userId) {
  const { rows } = await db.query(`
    SELECT id FROM conversations
    WHERE (participant1 = $1 AND participant2 = $2) OR (participant1 = $2 AND participant2 = $1)
  `, [userId, ASSISTANT_ID]);
  return rows[0] || null;
}

export async function createConversation(userId) {
  const { rows } = await db.query(
    `INSERT INTO conversations (participant1, participant2) VALUES ($1, $2) RETURNING id`,
    [userId, ASSISTANT_ID]
  );
  return rows[0];
}

export async function insertMessage(conversationId, senderId, content) {
  const { rows } = await db.query(
    `INSERT INTO messages (conversation_id, sender_id, content) VALUES ($1, $2, $3) RETURNING *`,
    [conversationId, senderId, content]
  );
  return rows[0];
}

export async function touchConversation(conversationId, lastMessage) {
  await db.query(
    `UPDATE conversations SET last_message = $1, last_message_at = NOW(), updated_at = NOW() WHERE id = $2`,
    [lastMessage.slice(0, 100), conversationId]
  );
}

// Historique récent pour donner du contexte à Gemini — sans ça, l'assistant "oublie"
// tout entre deux messages, même si tout est bien sauvegardé en base.
export async function findRecentMessages(conversationId, limit = 20) {
  const { rows } = await db.query(`
    SELECT sender_id, content, created_at
    FROM messages
    WHERE conversation_id = $1
    ORDER BY created_at DESC
    LIMIT $2
  `, [conversationId, limit]);
  return rows.reverse(); // ordre chronologique, du plus ancien au plus récent
}

/**
 * Récupère le contexte en direct de l'utilisateur pour alimenter l'IA :
 * solde réel, dernière commande, statut VIP, promotions actives, statut KYC.
 */
export async function getUserLiveContext(userId) {
  try {
    const [userRes, walletRes, orderRes, promoRes, kycRes] = await Promise.all([
      db.query(`SELECT username, is_premium, premium_until, is_verified, coins_balance FROM users WHERE id = $1`, [userId]).catch(() => ({ rows: [] })),
      db.query(`SELECT balance, currency FROM wallets WHERE user_id = $1`, [userId]).catch(() => ({ rows: [] })),
      db.query(`SELECT order_number, status, total_amount, currency, tracking_number FROM orders WHERE buyer_id = $1 ORDER BY created_at DESC LIMIT 1`, [userId]).catch(() => ({ rows: [] })),
      db.query(`SELECT id, target_views, delivered_views, status FROM video_promotions WHERE user_id = $1 AND status = 'active' ORDER BY created_at DESC LIMIT 1`, [userId]).catch(() => ({ rows: [] })),
      db.query(`SELECT status, category FROM verification_requests WHERE user_id = $1 ORDER BY created_at DESC LIMIT 1`, [userId]).catch(() => ({ rows: [] })),
    ]);

    return {
      user: userRes.rows[0] || {},
      wallet: walletRes.rows[0] || { balance: '0.00', currency: 'XOF' },
      latestOrder: orderRes.rows[0] || null,
      activePromotion: promoRes.rows[0] || null,
      kyc: kycRes.rows[0] || null,
    };
  } catch (err) {
    console.warn('Could not load user live context:', err.message);
    return null;
  }
}
