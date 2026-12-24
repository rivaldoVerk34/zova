import { db } from '../config/database.js';

// Transaction serveur séparée : la réservation est visible immédiatement par les autres requêtes.
const sql = (text, params) => db.systemTransaction((trx) => trx.query(text, params));

export function requireIdempotency(req, res, next) {
  const raw = req.headers['idempotency-key'];
  if (!req.user?.id || typeof raw !== 'string' || raw.trim().length < 8) return next();
  const key = `${req.user.id}:${raw.trim().slice(0, 100)}`;

  (async () => {
    await sql('DELETE FROM idempotency_keys WHERE key = $1 AND expires_at <= NOW()', [key]);
    const reserved = await sql(
      `INSERT INTO idempotency_keys (key, user_id, method, path) VALUES ($1,$2,$3,$4)
       ON CONFLICT (key) DO NOTHING RETURNING key`,
      [key, req.user.id, req.method, req.originalUrl]
    );
    if (!reserved.rows[0]) {
      const { rows: [old] } = await sql('SELECT path, response_status, response_body FROM idempotency_keys WHERE key = $1', [key]);
      if (old && old.path !== req.originalUrl) return res.status(422).json({ error: 'Clé déjà utilisée pour une autre opération' });
      if (old?.response_status) return res.status(old.response_status).json(old.response_body);
      return res.status(409).json({ error: 'Opération déjà en cours' });
    }
    const send = res.json.bind(res);
    res.json = (body) => {
      // Succès : on mémorise. Échec : on libère la clé pour permettre un nouvel essai.
      const done = res.statusCode < 400
        ? sql('UPDATE idempotency_keys SET response_status=$1, response_body=$2 WHERE key=$3', [res.statusCode, JSON.stringify(body), key])
        : sql('DELETE FROM idempotency_keys WHERE key = $1', [key]);
      done.catch((e) => console.error('Idempotence:', e.message)).finally(() => send(body));
      return res;
    };
    next();
  })().catch(next);
}
