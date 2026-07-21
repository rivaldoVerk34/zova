import * as impactRepo from './impact.repository.js';
import { toMetricsDTO, toTopCreatorDTO, toTopCharityDTO } from './impact.mapper.js';
import { redis } from '../config/redis.js';

const CACHE_KEY = 'impact:dashboard:v1';
const CACHE_TTL_SECONDS = 300;

export async function getImpactDashboard() {
  if (redis) {
    try {
      const cached = await redis.get(CACHE_KEY);
      if (cached) return JSON.parse(cached);
    } catch (err) {
      console.log('⚠️  Redis get impact dashboard échoué:', err.message);
    }
  }

  const [metricsRow, creatorsRows, charitiesRows] = await Promise.all([
    impactRepo.getAggregateMetrics(),
    impactRepo.getTopCreators(5),
    impactRepo.getTopCharities(5),
  ]);

  const payload = {
    metrics: toMetricsDTO(metricsRow),
    topCreators: creatorsRows.map(toTopCreatorDTO),
    topCharities: charitiesRows.map(toTopCharityDTO),
  };

  if (redis) {
    try {
      await redis.set(CACHE_KEY, JSON.stringify(payload), 'EX', CACHE_TTL_SECONDS);
    } catch (err) {
      console.log('⚠️  Redis set impact dashboard échoué:', err.message);
    }
  }

  return payload;
}
