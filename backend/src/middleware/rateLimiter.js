import rateLimit from 'express-rate-limit';
import { redis } from '../config/redis.js';

/**
 * Store Redis distribué pour express-rate-limit (compatible multi-instances).
 * Bascule silencieusement vers un compteur mémoire local si Redis est indisponible.
 */
function createDistributedStore(prefix, windowMs) {
  const localHits = new Map();

  return {
    async increment(key) {
      const redisKey = `rl:${prefix}:${key}`;
      if (redis && redis.status === 'ready') {
        try {
          const [[, totalHits], [, pttl0]] = await redis.multi().incr(redisKey).pttl(redisKey).exec();
          if (pttl0 < 0) await redis.pexpire(redisKey, windowMs);
          const pttl = pttl0 < 0 ? windowMs : pttl0;
          const resetTime = new Date(Date.now() + (pttl > 0 ? pttl : windowMs));
          return { totalHits, resetTime };
        } catch {
          // Fallback mémoire ci-dessous
        }
      }

      const now = Date.now();
      const entry = localHits.get(key);
      if (!entry || entry.resetAt <= now) {
        localHits.set(key, { hits: 1, resetAt: now + windowMs });
        return { totalHits: 1, resetTime: new Date(now + windowMs) };
      }
      entry.hits += 1;
      return { totalHits: entry.hits, resetTime: new Date(entry.resetAt) };
    },

    async decrement(key) {
      const redisKey = `rl:${prefix}:${key}`;
      if (redis && redis.status === 'ready') {
        try {
          await redis.decr(redisKey);
          return;
        } catch {}
      }
      const entry = localHits.get(key);
      if (entry && entry.hits > 0) entry.hits -= 1;
    },

    async resetKey(key) {
      const redisKey = `rl:${prefix}:${key}`;
      if (redis && redis.status === 'ready') {
        try {
          await redis.del(redisKey);
        } catch {}
      }
      localHits.delete(key);
    },
  };
}

const make = (prefix, max, windowMs, message) =>
  rateLimit({
    windowMs,
    max,
    standardHeaders: true,
    legacyHeaders: false,
    validate: { singleCount: false },
    store: createDistributedStore(prefix, windowMs),
    message: { success: false, error: message },
    skip: () => process.env.NODE_ENV === 'test',
  });

export const rateLimiter = {
  general: make('general', 300, 60_000, 'Trop de requêtes'),
  auth:    make('auth',    10,  900_000, 'Trop de tentatives'),
  otp:     make('otp',     5,   900_000, 'Trop de demandes OTP'),
  payment: make('payment', 10,  60_000,  'Trop de requêtes paiement'),
  bid:     make('bid',     20,  60_000,  'Trop d\'enchères. Patiente un instant.'),
  upload:  make('upload',  5,   600_000, 'Trop d\'uploads vidéo. Réessaie dans quelques minutes.'),
};
