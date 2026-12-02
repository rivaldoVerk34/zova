import * as authService from './auth.service.js';
import { toMeDTO, toSessionDTO } from './auth.mapper.js';
import { ok } from '../core/http/respond.js';

const device = (req) => ({
  ip:         req.ip,
  userAgent:  req.get('User-Agent'),
  deviceId:   req.get('X-Device-ID'),
  deviceName: req.get('X-Device-Name'),
  deviceType: req.get('X-Device-Type') || 'unknown',
});

const REFRESH_COOKIE_OPTS = {
  httpOnly: true,
  secure:   process.env.NODE_ENV === 'production',
  sameSite: process.env.NODE_ENV === 'production' ? 'strict' : 'lax',
  maxAge:   30 * 24 * 3600 * 1000,
  path:     '/api/v1/auth/refresh',
};

export async function register(req, res, next) {
  try {
    const result = await authService.register(req.body);
    res.status(201).json({ success: true, data: result });
  } catch (err) { next(err); }
}

const isMobileClient = (req) => req.get('X-Client-Platform') === 'mobile';

export async function login(req, res, next) {
  try {
    const result = await authService.login({ ...req.body, deviceInfo: device(req) });
    res.cookie('zova_refresh', result.refreshToken, REFRESH_COOKIE_OPTS);
    res.json({
      success: true,
      data: {
        user:         result.user,
        accessToken:  result.accessToken,
        // Le refresh token ne part en JSON que pour mobile/iOS (pas de cookie natif exploitable).
        // Le web s'appuie uniquement sur le cookie httpOnly — sinon une XSS pourrait le voler.
        refreshToken: isMobileClient(req) ? result.refreshToken : undefined,
        expiresIn:    result.expiresIn,
      },
    });
  } catch (err) { next(err); }
}

export async function refresh(req, res, next) {
  try {
    const refreshToken = req.cookies?.zova_refresh || req.body?.refreshToken;
    if (!refreshToken) return res.status(401).json({ success: false, error: { message: 'Refresh token manquant' } });

    const result = await authService.refreshTokens({ refreshToken });
    res.cookie('zova_refresh', result.refreshToken, REFRESH_COOKIE_OPTS);
    res.json({
      success: true,
      data: {
        accessToken:  result.accessToken,
        refreshToken: isMobileClient(req) ? result.refreshToken : undefined,
        expiresIn:    result.expiresIn,
      },
    });
  } catch (err) { next(err); }
}

export async function logout(req, res, next) {
  try {
    await authService.logout({ userId: req.user.id, allDevices: req.body?.allDevices === true });
    res.clearCookie('zova_refresh', { path: '/api/v1/auth/refresh' });
    res.json({ success: true, message: 'Déconnecté avec succès' });
  } catch (err) { next(err); }
}

export async function sendOtp(req, res, next) {
  try {
    const { identifier, purpose } = req.body;
    const channel = identifier.includes('@') ? 'email' : 'sms';
    const result  = await authService.sendOTP(null, identifier, channel, purpose);
    ok(res, result);
  } catch (err) { next(err); }
}

export async function verifyOtp(req, res, next) {
  try {
    ok(res, await authService.verifyOTP(req.body));
  } catch (err) { next(err); }
}

export async function changePassword(req, res, next) {
  try {
    ok(res, await authService.changePassword({ userId: req.user.id, ...req.body }));
  } catch (err) { next(err); }
}

export async function getMe(req, res, next) {
  try {
    const row = await authService.getMe(req.user.id);
    ok(res, toMeDTO(row));
  } catch (err) { next(err); }
}

export async function getSessions(req, res, next) {
  try {
    const rows = await authService.getSessions(req.user.id);
    ok(res, rows.map(toSessionDTO));
  } catch (err) { next(err); }
}

export async function saveFcmToken(req, res, next) {
  try {
    await authService.saveDeviceToken(req.user.id, req.body.token, req.body.platform);
    res.json({ success: true });
  } catch (err) { next(err); }
}
