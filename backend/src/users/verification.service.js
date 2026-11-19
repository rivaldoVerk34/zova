import { db } from '../config/database.js';
import { AppError, ValidationError, NotFoundError } from '../core/errors/AppError.js';

const ALLOWED_CATEGORIES = ['creator', 'business', 'public_figure', 'merchant'];
const ALLOWED_DOC_TYPES = ['id_card', 'passport', 'driver_license'];

/**
 * Soumet une demande officielle de badge vérifié (KYC).
 */
export async function submitVerificationRequest(userId, data) {
  const { fullName, category, documentType, documentUrl, bio } = data;

  if (!fullName || fullName.trim().length < 2) {
    throw new ValidationError('Le nom complet officiel est requis');
  }
  if (!ALLOWED_CATEGORIES.includes(category)) {
    throw new ValidationError(`Catégorie invalide. Choix: ${ALLOWED_CATEGORIES.join(', ')}`);
  }
  if (!ALLOWED_DOC_TYPES.includes(documentType)) {
    throw new ValidationError(`Type de document invalide. Choix: ${ALLOWED_DOC_TYPES.join(', ')}`);
  }
  if (!documentUrl || !documentUrl.startsWith('http')) {
    throw new ValidationError('Une pièce d\'identité valide et téléversée est requise');
  }

  return await db.transaction(async (trx) => {
    // 1. Vérifier si l'utilisateur est déjà vérifié
    const userRes = await trx.query(`SELECT is_verified FROM users WHERE id = $1`, [userId]);
    if (userRes.rows[0]?.is_verified) {
      throw new AppError('Ce compte bénéficie déjà du badge officiel vérifié', 400, 'ALREADY_VERIFIED');
    }

    // 2. Vérifier s'il a déjà une demande en attente
    const pendingRes = await trx.query(
      `SELECT id, created_at FROM verification_requests WHERE user_id = $1 AND status = 'pending'`,
      [userId]
    );
    if (pendingRes.rows.length > 0) {
      throw new AppError('Une demande de vérification est déjà en cours d\'examen par notre équipe', 400, 'PENDING_REQUEST_EXISTS');
    }

    // 3. Insérer la demande
    const { rows } = await trx.query(
      `INSERT INTO verification_requests
         (user_id, full_name, category, document_type, document_url, bio, status, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, 'pending', NOW(), NOW())
       RETURNING id, status, created_at`,
      [userId, fullName.trim(), category, documentType, documentUrl, bio ? bio.trim() : null]
    );

    // 4. Notification système de confirmation
    await trx.query(
      `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
       VALUES ($1, $1, 'system', $2, 'verification', 'Demande de vérification reçue 🛡️', 'Votre dossier est en cours de révision par notre équipe de conformité sous 24-48h.')`,
      [userId, rows[0].id]
    );

    return rows[0];
  });
}

/**
 * Récupère le statut de vérification de l'utilisateur.
 */
export async function getVerificationStatus(userId) {
  const userRes = await db.query(`SELECT is_verified FROM users WHERE id = $1`, [userId]);
  const isVerified = userRes.rows[0]?.is_verified || false;

  const requestRes = await db.query(
    `SELECT id, category, document_type, status, rejection_reason, created_at, reviewed_at
     FROM verification_requests
     WHERE user_id = $1
     ORDER BY created_at DESC
     LIMIT 1`,
    [userId]
  );

  return {
    is_verified: isVerified,
    latest_request: requestRes.rows[0] || null,
  };
}

/**
 * ADMIN: Liste les demandes en attente de vérification.
 */
export async function listVerificationRequests({ status = 'pending', limit = 20, offset = 0 } = {}) {
  const { rows } = await db.query(
    `SELECT vr.id, vr.user_id, vr.full_name, vr.category, vr.document_type,
            vr.document_url, vr.bio, vr.status, vr.created_at,
            u.username, u.email, u.avatar_url
     FROM verification_requests vr
     JOIN users u ON u.id = vr.user_id
     WHERE vr.status = $1
     ORDER BY vr.created_at ASC
     LIMIT $2 OFFSET $3`,
    [status, limit, offset]
  );
  return rows;
}

/**
 * ADMIN: Décision sur une demande (Approbation ou Rejet).
 */
export async function reviewVerificationRequest(requestId, adminId, decision, rejectionReason) {
  if (!['approved', 'rejected'].includes(decision)) {
    throw new ValidationError("La décision doit être 'approved' ou 'rejected'");
  }
  if (decision === 'rejected' && (!rejectionReason || rejectionReason.trim().length < 5)) {
    throw new ValidationError('Le motif du refus est obligatoire (min. 5 caractères)');
  }

  return await db.transaction(async (trx) => {
    const { rows } = await trx.query(
      `SELECT * FROM verification_requests WHERE id = $1 FOR UPDATE`,
      [requestId]
    );
    const req = rows[0];
    if (!req) throw new NotFoundError('Demande de vérification introuvable');
    if (req.status !== 'pending') {
      throw new AppError('Cette demande a déjà été traitée', 400, 'ALREADY_PROCESSED');
    }

    // 1. Mettre à jour la demande
    await trx.query(
      `UPDATE verification_requests
       SET status = $1, reviewed_by = $2, reviewed_at = NOW(), rejection_reason = $3, updated_at = NOW()
       WHERE id = $4`,
      [decision, adminId, decision === 'rejected' ? rejectionReason : null, requestId]
    );

    // 2. Si approuvé : passer users.is_verified à TRUE
    if (decision === 'approved') {
      await trx.query(
        `UPDATE users SET is_verified = TRUE, updated_at = NOW() WHERE id = $1`,
        [req.user_id]
      );
      await trx.query(
        `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
         VALUES ($1, $2, 'system', $3, 'verification', 'Félicitations ! Badge Vérifié Confirmé 🌟', 'Votre profil est officiellement vérifié avec le badge bleu ZOVA.')`,
        [req.user_id, adminId, requestId]
      );
    } else {
      await trx.query(
        `INSERT INTO notifications (recipient_id, actor_id, type, entity_id, entity_type, title, body)
         VALUES ($1, $2, 'system', $3, 'verification', 'Mise à jour concernant votre demande de vérification', $4)`,
        [req.user_id, adminId, requestId, `Votre demande n'a pas pu être validée : ${rejectionReason}`]
      );
    }

    // 3. Log d'audit
    await trx.query(
      `INSERT INTO audit_logs (user_id, action, entity_type, entity_id, new_values)
       VALUES ($1, $2, 'verification_request', $3, $4)`,
      [adminId, `verification.${decision}`, requestId, JSON.stringify({ userId: req.user_id, decision, rejectionReason })]
    );

    return { success: true, decision, requestId };
  });
}

