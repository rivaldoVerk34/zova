import * as trustService from './trust.service.js';
import { ok } from '../core/http/respond.js';

export async function getTrustScore(req, res, next) {
  try {
    const data = await trustService.getTrustScore(req.params.sellerId);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function submitReview(req, res, next) {
  try {
    const { rating, comment, deliveryRating, productQuality, communication, orderId } = req.body;
    await trustService.submitReview(req.params.sellerId, req.user.id, {
      rating, comment, deliveryRating, productQuality, communication, orderId,
    });
    res.json({ success: true, message: 'Avis enregistré' });
  } catch (err) { next(err); }
}
