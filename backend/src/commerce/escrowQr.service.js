import crypto from 'crypto';
import { db } from '../config/database.js';
import { AppError, ValidationError } from '../core/errors/AppError.js';

const QR_HMAC_SECRET = process.env.QR_HMAC_SECRET || process.env.JWT_SECRET || process.env.JWT_PRIVATE_KEY;
if (!QR_HMAC_SECRET) throw new Error('[escrowQr] Variable d\'env QR_HMAC_SECRET ou JWT_PRIVATE_KEY manquante — configure .env');
const PLATFORM_FEE_RATE = 0.05; // 5% de commission plateforme sur les ventes sécurisées

/**
 * Génère un QR Code cryptographique unique pour le déblocage du séquestre par le livreur/vendeur.
 */
export async function generateDeliveryQrToken(escrowId, sellerId) {
  const escrowRes = await db.query(
    `SELECT id, buyer_id, seller_id, amount, status FROM escrow_holds WHERE id = $1`,
    [escrowId]
  );

  const escrow = escrowRes.rows[0];
  if (!escrow) throw new ValidationError('Séquestre introuvable');
  if (escrow.seller_id !== sellerId) {
    throw new AppError('Accès non autorisé à ce séquestre', 403);
  }

  // Création du jeton HMAC unique
  const timestamp = Date.now();
  const rawPayload = `${escrowId}:${sellerId}:${escrow.buyer_id}:${timestamp}`;
  const signature = crypto
    .createHmac('sha256', QR_HMAC_SECRET)
    .update(rawPayload)
    .digest('hex');

  const qrToken = `ZOVA-ESCROW-${signature.substring(0, 32)}`;

  // Sauvegarder dans escrow_qr_logs
  await db.query(
    `INSERT INTO escrow_qr_logs (escrow_id, seller_id, buyer_id, qr_token, status)
     VALUES ($1, $2, $3, $4, 'generated')`,
    [escrowId, sellerId, escrow.buyer_id, qrToken]
  );

  return {
    escrowId,
    sellerId,
    buyerId: escrow.buyer_id,
    qrToken,
    payloadString: JSON.stringify({
      type: 'ZOVA_ESCROW_P2P',
      escrowId,
      qrToken,
      amount: escrow.amount,
    }),
  };
}

/**
 * Scanne et vérifie le QR Code par l'acheteur pour débloquer atomiquement les fonds du séquestre.
 * Déduit automatiquement la commission plateforme ZOVA (5%) et transfère le reste au vendeur.
 */
export async function verifyAndReleaseEscrowQr(qrToken, buyerId) {
  if (!qrToken) throw new ValidationError('Token QR requis');

  return await db.transaction(async (client) => {
    // 1. Rechercher le log QR avec verrouillage de ligne (anti-race-condition)
    const qrRes = await client.query(
      `SELECT id, escrow_id, seller_id, buyer_id, status 
       FROM escrow_qr_logs 
       WHERE qr_token = $1 FOR UPDATE`,
      [qrToken]
    );

    const qrLog = qrRes.rows[0];
    if (!qrLog) throw new ValidationError('Code QR de séquestre invalide ou expiré');
    if (qrLog.status === 'verified') {
      return {
        success: false,
        already_verified: true,
        message: 'Ce code QR a déjà été scanné et les fonds ont été libérés.',
      };
    }

    if (qrLog.buyer_id !== buyerId) {
      throw new AppError('Seul l\'acheteur désigné est autorisé à scanner ce code de déblocage.', 403);
    }

    // 2. Mettre à jour le log QR
    await client.query(
      `UPDATE escrow_qr_logs 
       SET status = 'verified', verified_at = NOW() 
       WHERE id = $1`,
      [qrLog.id]
    );

    // 3. Mettre à jour le statut du séquestre dans escrow_holds
    const escrowUpdateRes = await client.query(
      `UPDATE escrow_holds 
       SET status = 'released', released_at = NOW(), updated_at = NOW() 
       WHERE id = $1 
       RETURNING id, order_id, amount, seller_id, buyer_id`,
      [qrLog.escrow_id]
    );

    const releasedEscrow = escrowUpdateRes.rows[0];
    const totalAmount = releasedEscrow ? parseFloat(releasedEscrow.amount) : 0;

    // 4. Calcul de la commission plateforme (Monétisation ZOVA)
    const platformFee = Math.round(totalAmount * PLATFORM_FEE_RATE * 100) / 100;
    const sellerPayout = Math.max(0, totalAmount - platformFee);

    // 5. Créditer le solde net du vendeur (UPSERT)
    await client.query(
      `INSERT INTO wallet_balances (user_id, balance, currency, updated_at)
       VALUES ($1, $2, 'XOF', NOW())
       ON CONFLICT (user_id) DO UPDATE
       SET balance = wallet_balances.balance + EXCLUDED.balance, updated_at = NOW()`,
      [qrLog.seller_id, sellerPayout]
    );

    // 6. Enregistrer la transaction de commission plateforme (Revenu ZOVA)
    const feeTxnRef = 'FEE-ESCROW-' + Date.now();
    await client.query(
      `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'platform_fee', $4, 'XOF', 'completed', 'zova_escrow_commission')`,
      [qrLog.seller_id, releasedEscrow?.order_id || null, feeTxnRef, platformFee]
    );

    // 7. Enregistrer la transaction de déblocage vendeur
    const payoutTxnRef = 'PAYOUT-ESCROW-' + Date.now();
    await client.query(
      `INSERT INTO transactions (user_id, order_id, reference_number, type, amount, currency_code, status, gateway_name)
       VALUES ($1, $2, $3, 'escrow_release', $4, 'XOF', 'completed', 'zova_escrow_p2p')`,
      [qrLog.seller_id, releasedEscrow?.order_id || null, payoutTxnRef, sellerPayout]
    );

    // 8. Notifier le vendeur
    await client.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $2, 'sale', $3, 'order', 'Fonds débloqués par QR Code ! 📦', $4)`,
      [
        qrLog.seller_id,
        buyerId,
        releasedEscrow?.order_id || qrLog.escrow_id,
        `${sellerPayout} FCFA ont été crédités à votre portefeuille (commission ZOVA 5%: ${platformFee} FCFA).`,
      ]
    );

    return {
      success: true,
      escrow_id: qrLog.escrow_id,
      total_amount: totalAmount,
      seller_payout: sellerPayout,
      platform_fee: platformFee,
      seller_id: qrLog.seller_id,
      message: `🎉 Séquestre validé ! ${sellerPayout} FCFA ont été transférés au vendeur (Commission ZOVA 5%: ${platformFee} FCFA).`,
    };
  });
}
