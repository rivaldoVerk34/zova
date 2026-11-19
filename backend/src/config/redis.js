import 'dotenv/config';
import Redis from 'ioredis';

export let redis = null;

export async function connectRedis() {
  redis = new Redis(process.env.REDIS_URL || 'redis://localhost:6379', {
    maxRetriesPerRequest: 3,
    enableReadyCheck: true,
    retryStrategy: (times) => Math.min(times * 200, 3000),
    lazyConnect: false,
  });

  // Gestionnaire global d'erreur permanent pour éviter les crashs non capturés
  redis.on('error', (err) => {
    // Avertissement sans crasher le serveur Node.js
    if (process.env.NODE_ENV !== 'test') {
      console.warn('⚠️ [Redis Event]:', err.message);
    }
  });

  await new Promise((resolve, reject) => {
    redis.once('ready', resolve);
    redis.once('error', reject);
  });
}
