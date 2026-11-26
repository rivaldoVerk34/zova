import { db } from '../config/database.js';

/**
 * Middleware d'idempotence pour les endpoints financiers (paiements, achats groupés, super-chat, retraits).
 * Si le client envoie `Idempotency-Key`, toute requête répétée renvoie la réponse déjà enregistrée
 * sans ré-exécuter le débit.
 */
export function requireIdempotency(req, res, next) {
  const key = req.headers['idempotency-key'];
  if (!key || typeof key !== 'string' || key.trim().length < 8) {
    return next();
  }

  const trimmedKey = `${req.user?.id || 'anon'}:${key.trim().slice(0, 100)}`;

  (async () => {
    try {
      const existing = await db.query(
        `SELECT response_status, response_body FROM idempotency_keys
         WHERE key = $1 AND expires_at > NOW()`,
        [trimmedKey]
      );

      if (existing.rows.length > 0 && existing.rows[0].response_status) {
        return res.status(existing.rows[0].response_status).json(existing.rows[0].response_body);
      }

      if (req.user?.id) {
        await db.query(
          `INSERT INTO idempotency_keys (key, user_id, method, path)
           VALUES ($1, $2, $3, $4)
           ON CONFLICT (key) DO NOTHING`,
          [trimmedKey, req.user.id, req.method, req.originalUrl]
        );
      }

      const originalJson = res.json.bind(res);
      res.json = (body) => {
        if (req.user?.id && res.statusCode < 500) {
          db.query(
            `UPDATE idempotency_keys SET response_status = $1, response_body = $2 WHERE key = $3`,
            [res.statusCode, JSON.stringify(body), trimmedKey]
          ).catch(() => {});
        }
        return originalJson(body);
      };

      next();
    } catch (err) {
      next();
    }
  })();
}

