import * as promoteService from './promote.service.js';
import { ok } from '../core/http/respond.js';

export function getPackages(req, res) {
  ok(res, promoteService.getPromotionPackages());
}

export async function createPromotion(req, res, next) {
  try {
    const result = await promoteService.createPromotion(req.user.id, req.body);
    res.status(201).json({ success: true, data: result });
  } catch (err) { next(err); }
}

export async function getMyPromotions(req, res, next) {
  try {
    const list = await promoteService.getUserPromotions(req.user.id);
    ok(res, list);
  } catch (err) { next(err); }
}

export async function trackView(req, res, next) {
  try {
    await promoteService.trackPromotedView(req.params.promotionId);
    ok(res, { tracked: true });
  } catch (err) { next(err); }
}

