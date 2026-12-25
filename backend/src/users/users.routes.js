import { Router }                 from 'express';
import { body, validationResult } from 'express-validator';
import { db }                     from '../config/database.js';
import { redis }                  from '../config/redis.js';
import { authenticate }           from '../middleware/authenticate.js';
import bcrypt                     from 'bcryptjs';
import * as gamificationController from './gamification.controller.js';

const router   = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    console.log('🔴 Validation échouée:', JSON.stringify(errors.array(), null, 2));
    return res.status(422).json({ success: false, errors: errors.array() });
  }
  next();
};

// ── GAMIFICATION & REWARDS ────────────────────────────────────
router.get('/rewards/status', authenticate, gamificationController.getStatus);
router.post('/rewards/daily-claim', authenticate, gamificationController.claimDaily);
router.post('/rewards/spin-wheel', authenticate, gamificationController.spinWheel);

// GET /api/v1/users/search — recherche d'utilisateurs par nom d'utilisateur
router.get('/search', async (req, res, next) => {
  try {
    const q = (req.query.q || '').trim();
    if (!q) return res.json({ success: true, data: [] });

    const { rows } = await db.query(`
      SELECT id, username, display_name, avatar_url, is_verified
      FROM users
      WHERE status = 'active'
        AND (username ILIKE $1 OR display_name ILIKE $1)
      ORDER BY is_verified DESC, username ASC
      LIMIT 20
    `, [`%${q}%`]);

    res.json({ success: true, data: rows });
  } catch (err) { next(err); }
});

// GET /api/v1/users/:username — profil public
router.get('/:username', async (req, res, next) => {
  try {
    const key    = `profile:${req.params.username.toLowerCase()}`;
    const cached = await redis.get(key);
    if (cached) return res.json({ success: true, data: JSON.parse(cached), cached: true });

    const { rows } = await db.query(`
      SELECT u.id, u.username, u.display_name, u.avatar_url, u.cover_url,
             u.bio, u.website_url, u.is_verified, u.is_creator,
             u.country_code, u.created_at,
             p.followers_count::int, p.following_count::int, p.videos_count,
             p.total_likes, p.total_views, p.creator_score, p.category
      FROM users u
      LEFT JOIN user_profiles p ON p.user_id = u.id
      WHERE LOWER(u.username) = LOWER($1)
        AND u.deleted_at IS NULL AND u.status = 'active'
    `, [req.params.username]);

    if (!rows[0]) return res.status(404).json({ success: false, error: { message: 'Utilisateur introuvable' } });
    await redis.setex(key, 300, JSON.stringify(rows[0]));
    res.json({ success: true, data: rows[0] });
  } catch (err) { next(err); }
});

// GET /api/v1/users/me/profile
router.get('/me/profile', authenticate, async (req, res, next) => {
  try {
    const { rows } = await db.query(`
      SELECT u.id, u.username, u.email, u.phone_number, u.display_name,
             u.avatar_url, u.cover_url, u.bio, u.website_url,
             u.role, u.status, u.is_verified, u.is_creator,
             u.country_code, u.language_code, u.created_at,
             p.followers_count::int, p.following_count::int, p.videos_count,
             p.total_likes::int, p.total_views::int, p.total_sales, p.total_revenue::float8, p.creator_score::float8,
             s.dark_mode, s.currency_code, s.private_account, s.allow_comments,
             s.push_new_follower, s.push_likes, s.push_comments, s.push_orders,
             cb.balance as coin_balance
      FROM users u
      LEFT JOIN user_profiles p  ON p.user_id  = u.id
      LEFT JOIN user_settings s  ON s.user_id  = u.id
      LEFT JOIN coin_balances cb ON cb.user_id = u.id
      WHERE u.id = $1 AND u.deleted_at IS NULL
    `, [req.user.id]);

    if (!rows[0]) return res.status(404).json({ success: false, error: { message: 'Profil introuvable' } });
    res.json({ success: true, data: rows[0] });
  } catch (err) { next(err); }
});

// PATCH /api/v1/users/me
router.patch('/me', authenticate,
  [
    body('displayName').optional().isLength({ max: 100 }),
    body('bio').optional().isLength({ max: 500 }).withMessage('Bio max 500 caractères'),
    body('websiteUrl').optional({ checkFalsy: true }).isURL().withMessage('URL invalide'),
    body('countryCode').optional().isLength({ min: 2, max: 2 }),
    body('avatarUrl').optional(),
    body('coverUrl').optional(),
  ],
  validate,
  async (req, res, next) => {
    try {
      const { displayName, bio, websiteUrl, countryCode, languageCode, avatarUrl, coverUrl } = req.body;
      const { rows } = await db.query(`
        UPDATE users SET
          display_name  = COALESCE($1, display_name),
          bio           = COALESCE($2, bio),
          website_url   = COALESCE($3, website_url),
          country_code  = COALESCE($4, country_code),
          language_code = COALESCE($5, language_code),
          avatar_url    = COALESCE($6, avatar_url),
          cover_url     = COALESCE($7, cover_url),
          updated_at    = NOW()
        WHERE id = $8
        RETURNING id, username, display_name, avatar_url, cover_url, bio, website_url, country_code, language_code, updated_at
      `, [displayName||null, bio||null, websiteUrl||null, countryCode||null, languageCode||null, avatarUrl||null, coverUrl||null, req.user.id]);

      if (rows[0]?.username) {
        await redis.del(`profile:${rows[0].username.toLowerCase()}`);
      }
      await db.query(`INSERT INTO audit_logs (user_id, action, entity_type, entity_id) VALUES ($1,'user.profile_updated','user',$1)`, [req.user.id]);
      res.json({ success: true, data: rows[0] });
    } catch (err) { next(err); }
  }
);

// PATCH /api/v1/users/me/settings
router.patch('/me/settings', authenticate,
  [
    body('darkMode').optional().isBoolean(),
    body('privateAccount').optional().isBoolean(),
    body('allowComments').optional().isBoolean(),
    body('currencyCode').optional().isLength({ min: 3, max: 3 }),
    body('pushNewFollower').optional().isBoolean(),
    body('pushLikes').optional().isBoolean(),
    body('pushComments').optional().isBoolean(),
    body('pushOrders').optional().isBoolean(),
  ],
  validate,
  async (req, res, next) => {
    try {
      const { darkMode, privateAccount, allowComments, currencyCode,
              pushNewFollower, pushLikes, pushComments, pushOrders } = req.body;
      const { rows } = await db.query(`
        UPDATE user_settings SET
          dark_mode         = COALESCE($1, dark_mode),
          private_account   = COALESCE($2, private_account),
          allow_comments    = COALESCE($3, allow_comments),
          currency_code     = COALESCE($4, currency_code),
          push_new_follower = COALESCE($5, push_new_follower),
          push_likes        = COALESCE($6, push_likes),
          push_comments     = COALESCE($7, push_comments),
          push_orders       = COALESCE($8, push_orders),
          updated_at        = NOW()
        WHERE user_id = $9
        RETURNING *
      `, [darkMode??null, privateAccount??null, allowComments??null, currencyCode||null,
          pushNewFollower??null, pushLikes??null, pushComments??null, pushOrders??null, req.user.id]);
      res.json({ success: true, data: rows[0] });
    } catch (err) { next(err); }
  }
);

// POST /api/v1/users/me/addresses
router.post('/me/addresses', authenticate,
  [
    body('label').notEmpty(),
    body('fullName').notEmpty().withMessage('Nom complet requis'),
    body('addressLine1').notEmpty().withMessage('Adresse requise'),
    body('city').notEmpty().withMessage('Ville requise'),
    body('countryCode').isLength({ min: 2, max: 2 }).withMessage('Code pays requis'),
  ],
  validate,
  async (req, res, next) => {
    try {
      const { label, fullName, addressLine1, addressLine2,
              city, state, postalCode, countryCode, phone, isDefault } = req.body;
      if (isDefault) {
        await db.query(`UPDATE user_addresses SET is_default = FALSE WHERE user_id = $1`, [req.user.id]);
      }
      const { rows } = await db.query(`
        INSERT INTO user_addresses
          (user_id, label, full_name, address_line1, address_line2,
           city, state, postal_code, country_code, phone, is_default)
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)
        RETURNING *
      `, [req.user.id, label, fullName, addressLine1, addressLine2||null,
          city, state||null, postalCode||null, countryCode, phone||null, isDefault||false]);
      res.status(201).json({ success: true, data: rows[0] });
    } catch (err) { next(err); }
  }
);

// GET /api/v1/users/me/addresses
router.get('/me/addresses', authenticate, async (req, res, next) => {
  try {
    const { rows } = await db.query(`
      SELECT * FROM user_addresses WHERE user_id = $1 ORDER BY is_default DESC, created_at DESC
    `, [req.user.id]);
    res.json({ success: true, data: rows });
  } catch (err) { next(err); }
});

// DELETE /api/v1/users/me/addresses/:id
router.delete('/me/addresses/:id', authenticate, async (req, res, next) => {
  try {
    const { rowCount } = await db.query(
      `DELETE FROM user_addresses WHERE id = $1 AND user_id = $2`,
      [req.params.id, req.user.id]
    );
    if (!rowCount) return res.status(404).json({ success: false, error: { message: 'Adresse introuvable' } });
    res.json({ success: true, message: 'Adresse supprimée' });
  } catch (err) { next(err); }
});

// GET /api/v1/users/me/stats
router.get('/me/stats', authenticate, async (req, res, next) => {
  try {
    const { rows } = await db.query(`
      SELECT
        p.followers_count::int, p.following_count::int, p.videos_count,
        p.total_likes::int, p.total_views::int, p.total_sales, p.total_revenue::float8, p.creator_score::float8,
        (SELECT COUNT(*) FROM orders WHERE seller_id = $1 AND status = 'delivered') as completed_orders,
        (SELECT COUNT(*) FROM orders WHERE seller_id = $1 AND status = 'pending')   as pending_orders,
        (SELECT COALESCE(available_balance,0) FROM (SELECT id, user_id, balance AS available_balance, pending_balance, total_earned, total_withdrawn, currency AS currency_code, updated_at FROM wallet_balances WHERE currency = 'XOF') w WHERE user_id = $1) as wallet_balance,
        (SELECT balance FROM coin_balances WHERE user_id = $1) as coin_balance
      FROM user_profiles p WHERE p.user_id = $1
    `, [req.user.id]);
    res.json({ success: true, data: rows[0] || {} });
  } catch (err) { next(err); }
});

// POST /api/v1/users/me/delete — suppression RGPD
router.post('/me/delete', authenticate,
  [body('password').notEmpty().withMessage('Mot de passe requis')],
  validate,
  async (req, res, next) => {
    try {
      const { rows } = await db.query(`SELECT password_hash FROM users WHERE id = $1`, [req.user.id]);
      const valid = await bcrypt.compare(req.body.password, rows[0].password_hash);
      if (!valid) return res.status(400).json({ success: false, error: { message: 'Mot de passe incorrect' } });
      const { rows: [open] } = await db.query(`SELECT
        (SELECT COALESCE(SUM(balance + pending_balance),0) FROM wallet_balances WHERE user_id = $1) > 0
        OR EXISTS (SELECT 1 FROM escrow_holds WHERE (buyer_id = $1 OR seller_id = $1) AND status IN ('held','disputed','refund_pending'))
        OR EXISTS (SELECT 1 FROM payouts WHERE creator_id = $1 AND status = 'pending') AS money`, [req.user.id]);
      if (open.money) return res.status(409).json({ success: false, error: { message: 'Retirez votre solde et terminez vos commandes avant de supprimer le compte' } });
      await db.transaction(async (trx) => {
        await trx.query(`UPDATE users SET deleted_at=NOW(), status='deleted', email='deleted+' || id || '@deleted.invalid', phone_number=NULL WHERE id=$1`, [req.user.id]);
        await trx.query(`UPDATE auth_sessions SET is_active=FALSE WHERE user_id=$1`, [req.user.id]);
        await trx.query(`INSERT INTO data_deletion_requests (user_id,status) VALUES ($1,'pending')`, [req.user.id]);
        await trx.query(`INSERT INTO audit_logs (user_id,action,entity_type,entity_id) VALUES ($1,'user.delete_requested','user',$1)`, [req.user.id]);
      });
      await redis.del(`session:${req.user.id}`);
      res.json({ success: true, message: 'Compte désactivé. Votre demande de suppression des données est enregistrée.' });
    } catch (err) { next(err); }
  }
);

// POST /api/v1/users/me/avatar
router.post('/me/avatar', authenticate, async (req, res, next) => {
  try {
    const multer = (await import('multer')).default;
    const { Readable } = await import('stream');
    const cloudinary = (await import('../config/cloudinary.js')).default;
    const upload = multer({ storage: multer.memoryStorage(), limits: { fileSize: 5 * 1024 * 1024 } });
    upload.single('avatar')(req, res, async (err) => {
      if (err) return res.status(400).json({ success: false, error: { message: err.message } });
      if (!req.file) return res.status(400).json({ success: false, error: { message: 'Aucun fichier' } });

      try {
        const stream = cloudinary.uploader.upload_stream(
          { folder: 'zova/avatars/' + req.user.id, transformation: [{ width: 400, height: 400, crop: 'fill' }] },
          async (error, result) => {
            let avatarUrl = result?.secure_url;
            if (error || !avatarUrl) {
              const mime = req.file.mimetype || 'image/jpeg';
              avatarUrl = `data:${mime};base64,${req.file.buffer.toString('base64')}`;
            }
            const { rows } = await db.query(
              'UPDATE users SET avatar_url = $1, updated_at = NOW() WHERE id = $2 RETURNING avatar_url',
              [avatarUrl, req.user.id]
            );
            res.json({ success: true, data: { avatar_url: rows[0].avatar_url } });
          }
        );
        Readable.from(req.file.buffer).pipe(stream);
      } catch (_) {
        const mime = req.file.mimetype || 'image/jpeg';
        const avatarUrl = `data:${mime};base64,${req.file.buffer.toString('base64')}`;
        const { rows } = await db.query(
          'UPDATE users SET avatar_url = $1, updated_at = NOW() WHERE id = $2 RETURNING avatar_url',
          [avatarUrl, req.user.id]
        );
        res.json({ success: true, data: { avatar_url: rows[0].avatar_url } });
      }
    });
  } catch (err) { next(err); }
});

// ── VÉRIFICATION OFFICIELLE (BADGE BLEU KYC) ──────────────────
import * as verifService from './verification.service.js';

// Téléversement sécurisé de pièce d'identité
router.post('/verification-document', authenticate, async (req, res, next) => {
  try {
    const multer = (await import('multer')).default;
    const { Readable } = await import('stream');
    const cloudinary = (await import('../config/cloudinary.js')).default;
    const upload = multer({
      storage: multer.memoryStorage(),
      limits: { fileSize: 10 * 1024 * 1024 }, // 10MB max
    });

    upload.single('document')(req, res, async (err) => {
      if (err) return res.status(400).json({ success: false, error: { message: err.message } });
      if (!req.file) return res.status(400).json({ success: false, error: { message: 'Fichier requis' } });

      try {
        const stream = cloudinary.uploader.upload_stream(
          { folder: `zova/verification/${req.user.id}`, resource_type: 'auto' },
          (error, result) => {
            if (error || !result?.secure_url) {
              return res.status(500).json({ success: false, error: { message: 'Erreur téléversement Cloudinary' } });
            }
            res.json({ success: true, data: { document_url: result.secure_url } });
          }
        );
        Readable.from(req.file.buffer).pipe(stream);
      } catch (uploadErr) {
        next(uploadErr);
      }
    });
  } catch (err) { next(err); }
});

// Soumission de la demande KYC
router.post(
  '/verify-request',
  authenticate,
  [
    body('fullName').trim().isLength({ min: 2, max: 150 }).withMessage('Nom complet requis (2-150 caractères)'),
    body('category').isIn(['creator', 'business', 'public_figure', 'merchant']).withMessage('Catégorie invalide'),
    body('documentType').isIn(['id_card', 'passport', 'driver_license']).withMessage('Type de document invalide'),
    body('documentUrl').isURL().withMessage('URL du document invalide'),
    body('bio').optional().trim().isLength({ max: 1000 }),
  ],
  validate,
  async (req, res, next) => {
    try {
      const result = await verifService.submitVerificationRequest(req.user.id, req.body);
      res.status(201).json({ success: true, data: result });
    } catch (err) { next(err); }
  }
);

// Consultation du statut de vérification
router.get('/verification-status', authenticate, async (req, res, next) => {
  try {
    const status = await verifService.getVerificationStatus(req.user.id);
    res.json({ success: true, data: status });
  } catch (err) { next(err); }
});

export default router;