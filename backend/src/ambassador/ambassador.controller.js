import * as ambassadorService from './ambassador.service.js';
import { ok } from '../core/http/respond.js';

export async function getMyProfile(req, res, next) {
  try {
    const data = await ambassadorService.getMyProfile(req.user.id, req.user.username);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function useReferralCode(req, res, next) {
  try {
    await ambassadorService.useReferralCode(req.user.id, req.body.code);
    res.json({ success: true, message: 'Code appliqué ! Tu as rejoint le réseau ZOVA.' });
  } catch (err) { next(err); }
}

export async function getLeaderboard(req, res, next) {
  try {
    const data = await ambassadorService.getLeaderboard();
    ok(res, data);
  } catch (err) { next(err); }
}
