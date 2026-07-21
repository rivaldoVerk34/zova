import * as oauthRepo from './oauth.repository.js';
import * as authRepo from './auth.repository.js';
import { generateTokens } from './auth.tokens.js';
import { AppError } from '../core/errors/AppError.js';

function usernameFromEmail(email) {
  return email.split('@')[0].replace(/[^a-zA-Z0-9._]/g, '') + '_' + Math.floor(Math.random() * 999);
}

async function findOrCreateUser({ provider, providerId, email, name, avatarUrl }) {
  if (!email) throw new AppError(`Email ${provider} manquant`, 400, `${provider.toUpperCase()}_NO_EMAIL`);

  let user = await oauthRepo.findByProvider(provider, providerId);
  if (user) return user;

  const byEmail = await oauthRepo.findByEmail(email);
  if (byEmail) {
    await oauthRepo.linkProvider(byEmail.id, provider, providerId);
    return byEmail;
  }

  return oauthRepo.createOAuthUser({
    username: usernameFromEmail(email),
    email,
    avatarUrl,
    displayName: name,
    provider,
    providerId,
  });
}

export async function loginWithGoogle(idToken) {
  const { OAuth2Client } = await import('google-auth-library');
  const client = new OAuth2Client(process.env.GOOGLE_CLIENT_ID_WEB);

  const ticket = await client.verifyIdToken({
    idToken,
    audience: [
      process.env.GOOGLE_CLIENT_ID_WEB,
      process.env.GOOGLE_CLIENT_ID_ANDROID,
      process.env.GOOGLE_CLIENT_ID_IOS,
    ],
  });

  const payload = ticket.getPayload();
  const { sub: googleId, email, name, picture } = payload;

  const user = await findOrCreateUser({ provider: 'google', providerId: googleId, email, name, avatarUrl: picture });
  const tokens = generateTokens(user);
  await authRepo.insertAuditLog(user.id, 'user.login.google');

  return {
    user: {
      id: user.id,
      username: user.username,
      email: user.email,
      role: user.role || 'user',
      isVerified: user.is_verified ?? true,
      isCreator: user.is_creator ?? false,
    },
    accessToken: tokens.accessToken,
    refreshToken: tokens.refreshToken,
    expiresIn: 900,
  };
}

export async function loginWithFacebook(accessToken) {
  if (!accessToken) throw new AppError('Token manquant', 400, 'MISSING_TOKEN');

  const fbRes = await fetch(`https://graph.facebook.com/me?fields=id,name,email,picture&access_token=${accessToken}`);
  const fbData = await fbRes.json();

  if (fbData.error) throw new AppError(fbData.error.message, 401, 'FACEBOOK_AUTH_ERROR');

  const { id: facebookId, name, email, picture } = fbData;
  const avatarUrl = picture?.data?.url || null;

  const user = await findOrCreateUser({ provider: 'facebook', providerId: facebookId, email, name, avatarUrl });
  const tokens = generateTokens(user);
  await authRepo.insertAuditLog(user.id, 'user.login.facebook');

  return {
    user,
    accessToken: tokens.accessToken,
    refreshToken: tokens.refreshToken,
    expiresIn: 900,
  };
}
