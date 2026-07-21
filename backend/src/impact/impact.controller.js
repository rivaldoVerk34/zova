import * as impactService from './impact.service.js';
import { ok } from '../core/http/respond.js';

export async function getDashboard(req, res, next) {
  try {
    const data = await impactService.getImpactDashboard();
    ok(res, data);
  } catch (err) { next(err); }
}
