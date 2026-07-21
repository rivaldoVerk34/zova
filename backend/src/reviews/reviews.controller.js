import * as reviewsService from './reviews.service.js';
import { ok, created } from '../core/http/respond.js';

export async function listByProduct(req, res, next) {
  try {
    const result = await reviewsService.listByProduct(req.params.productId, req.query);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function createReview(req, res, next) {
  try {
    const data = await reviewsService.createReview(req.params.productId, req.user.id, req.body);
    created(res, data);
  } catch (err) { next(err); }
}

export async function replyToReview(req, res, next) {
  try {
    const data = await reviewsService.replyToReview(req.params.id, req.user.id, req.body.reply);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function voteHelpful(req, res, next) {
  try {
    const data = await reviewsService.voteHelpful(req.params.id);
    ok(res, data);
  } catch (err) { next(err); }
}
