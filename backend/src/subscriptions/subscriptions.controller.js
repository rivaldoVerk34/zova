import * as subService from './subscriptions.service.js';
import { ok } from '../core/http/respond.js';

export function getTiers(req, res) {
  ok(res, subService.getSubscriptionTiers());
}

export async function getMySubscription(req, res, next) {
  try {
    const data = await subService.getUserSubscription(req.user.id);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function subscribe(req, res, next) {
  try {
    const tier = req.body?.tier || 'monthly';
    const result = await subService.subscribeWithWallet(req.user.id, tier);
    res.status(201).json({ success: true, data: result });
  } catch (err) { next(err); }
}

export async function cancelRenew(req, res, next) {
  try {
    const result = await subService.cancelAutoRenew(req.user.id);
    ok(res, result);
  } catch (err) { next(err); }
}

