import * as oauthService from './oauth.service.js';
import * as authService from './auth.service.js';
import { ok } from '../core/http/respond.js';

export async function loginWithGoogle(req, res, next) {
  try {
    const data = await oauthService.loginWithGoogle(req.body.idToken);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function loginWithFacebook(req, res, next) {
  try {
    const data = await oauthService.loginWithFacebook(req.body.accessToken);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function resetPassword(req, res, next) {
  try {
    const data = await authService.resetPasswordWithOtp(req.body);
    ok(res, data);
  } catch (err) { next(err); }
}
