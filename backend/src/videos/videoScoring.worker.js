import { db }    from '../config/database.js';
import { redis } from '../config/redis.js';

const RANKED_KEY           = 'videos:ranked:global';
const RECOMPUTE_INTERVAL   = 2 * 60 * 1000; // 2 minutes
const CANDIDATE_WINDOW_DAYS = 14;           // fenêtre de fraîcheur du feed

export async function recomputeGlobalRanking() {
  const { rows } = await db.query(`
    SELECT
      v.id,
      (
        LEAST(v.likes_count::float / NULLIF(v.views_count,0) * 100, 100) * 0.30 +
        LEAST((v.likes_count + v.comments_count*2 + v.shares_count*3)::float/1000, 100) * 0.25 +
        GREATEST(0, 100 - EXTRACT(EPOCH FROM (NOW()-v.published_at))/3600 * 1.4) * 0.20 +
        CASE WHEN v.has_products THEN 5 ELSE 0 END
      ) AS score
    FROM videos v
    JOIN users u ON u.id = v.creator_id
    WHERE v.status = 'active'
      AND v.visibility = 'public'
      AND v.deleted_at IS NULL
      AND u.status = 'active'
      AND v.published_at > NOW() - INTERVAL '14 days'
  `);

  if (rows.length === 0) return;

  const tempKey = `${RANKED_KEY}:next`;
  const pipeline = redis.pipeline();
  pipeline.del(tempKey);
  for (const row of rows) {
    pipeline.zadd(tempKey, row.score || 0, row.id);
  }
  await pipeline.exec();

  await redis.rename(tempKey, RANKED_KEY);
  console.log(`✅ Ranking global recalculé : ${rows.length} vidéos`);
}

export function startScoringWorker() {
  recomputeGlobalRanking().catch(err => console.error('❌ Scoring initial:', err));
  setInterval(() => {
    recomputeGlobalRanking().catch(err => console.error('❌ Recompute scoring:', err));
  }, RECOMPUTE_INTERVAL);
}
