import 'dotenv/config';
import pg from 'pg';
import { AsyncLocalStorage } from 'async_hooks';

const { Pool } = pg;

// Pool "propriétaire" — contourne RLS. Réservé aux flux pré-authentification
// (login, register, refresh, OTP) où l'utilisateur n'est pas encore identifié.
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 15000,
  keepAlive: true,
});

// Pool applicatif — soumis à RLS. Utilisé pour tout le reste de l'application,
// une fois l'utilisateur authentifié.
const appPool = new Pool({
  connectionString: process.env.DATABASE_APP_URL || process.env.DATABASE_URL,
  max: 30,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 15000,
  keepAlive: true,
});

// Pool de lecture dédiée (réplica PostgreSQL si READ_DATABASE_URL est défini)
const readPool = process.env.READ_DATABASE_URL
  ? new Pool({
      connectionString: process.env.READ_DATABASE_URL,
      max: 40,
      idleTimeoutMillis: 30000,
      connectionTimeoutMillis: 15000,
      keepAlive: true,
    })
  : pool;

pool.on('error', (err) => console.error('DB error (owner pool):', err.message));
appPool.on('error', (err) => console.error('DB error (app pool):', err.message));
if (readPool !== pool) {
  readPool.on('error', (err) => console.error('DB error (read pool):', err.message));
}

// Garde le client RLS actif pendant toute la durée d'une requête HTTP,
// sans avoir à changer la signature de db.query() dans les repositories existants.
const requestContext = new AsyncLocalStorage();

export const db = {
  // Utilisé par les repositories existants — transparent : si un contexte RLS
  // est actif (posé par le middleware rlsContext), on l'utilise ; sinon, pool propriétaire classique.
  query: (text, params) => {
    const ctx = requestContext.getStore();
    if (ctx?.client) return ctx.client.query(text, params);
    return pool.query(text, params);
  },
  readQuery: (text, params) => {
    const ctx = requestContext.getStore();
    if (ctx?.client) return ctx.client.query(text, params);
    return readPool.query(text, params);
  },
  systemTransaction: (fn) => requestContext.exit(() => db.transaction(fn)),
  transaction: async (fn) => {
    const ctx = requestContext.getStore();
    if (ctx?.client) {
      // Déjà dans une transaction RLS ouverte par le middleware : on réutilise le même client,
      // pas de nouveau BEGIN/COMMIT imbriqué.
      const sp = `sp_${Math.random().toString(36).slice(2, 10)}`;
      await ctx.client.query(`SAVEPOINT ${sp}`);
      try {
        const result = await fn(ctx.client);
        await ctx.client.query(`RELEASE SAVEPOINT ${sp}`);
        return result;
      } catch (err) {
        await ctx.client.query(`ROLLBACK TO SAVEPOINT ${sp}`);
        throw err;
      }
    }
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const result = await fn(client);
      await client.query('COMMIT');
      return result;
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  },
};

// Ouvre une connexion RLS pour la durée d'une requête HTTP : à appeler par le middleware,
// jamais directement par un repository.
// Pour les scripts/workers : ouvre le contexte RLS, exécute fn (async), commit/release
// automatiquement une fois fn entièrement terminée (fn DOIT être async et être awaitée).
export async function withRlsContext(userId, userRole, fn) {
  const client = await appPool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      "SELECT set_config('app.current_user_id', $1, true), set_config('app.user_role', $2, true)",
      [userId || '00000000-0000-0000-0000-000000000000', userRole || '']
    );
    const result = await requestContext.run({ client }, fn);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// Pour Express : Express next() ne renvoie jamais une promesse représentant "la requête
// est terminée", donc on ne peut pas COMMIT juste après next(). On garde la transaction
// ouverte jusqu'à ce que la RÉPONSE HTTP se termine réellement (res.on('finish'/'close')).
export async function openRlsContextForRequest(userId, userRole, req, res, next) {
  const client = await appPool.connect();
  let closed = false;

  const finish = async (commit) => {
    if (closed) return;
    closed = true;
    try {
      await client.query(commit ? 'COMMIT' : 'ROLLBACK');
    } catch (e) {
      console.error('Erreur commit/rollback RLS:', e.message);
    } finally {
      client.release();
    }
  };

  try {
    await client.query('BEGIN');
    await client.query(
      "SELECT set_config('app.current_user_id', $1, true), set_config('app.user_role', $2, true)",
      [userId || '00000000-0000-0000-0000-000000000000', userRole || '']
    );
  } catch (err) {
    await finish(false);
    return next(err);
  }

  res.on('finish', () => finish(true));
  res.on('close', () => finish(false));

  requestContext.run({ client }, () => next());
}

export async function connectDB() {
  const client = await pool.connect();
  await client.query('SELECT 1');
  client.release();
  console.log('✅ PostgreSQL connecté (pool propriétaire)');

  const appClient = await appPool.connect();
  await appClient.query('SELECT 1');
  appClient.release();
  console.log('✅ PostgreSQL connecté (pool applicatif RLS)');
}

export async function closeDB() {
  const closings = [pool.end(), appPool.end()];
  if (readPool !== pool) closings.push(readPool.end());
  await Promise.allSettled(closings);
}
