import jwt from 'jsonwebtoken';
import { AppError } from './errorHandler.js';
import { redis } from '../config/redis.js';
import { openRlsContextForRequest } from '../config/database.js';

export async function authenticate(req, res, next) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer '))
    return next(new AppError('Token manquant', 401, 'MISSING_TOKEN'));

  let decoded;
  try {
    decoded = jwt.verify(header.slice(7), process.env.JWT_PRIVATE_KEY, { algorithms: ['HS256'] });
  } catch {
    return next(new AppError('Token invalide', 401, 'INVALID_TOKEN'));
  }

  req.user = decoded;

  let banned = false;
  try {
    const session = await redis.get(`session:${decoded.id}`);
    if (session) {
      const { status } = JSON.parse(session);
      if (status === 'banned' || status === 'suspended') banned = true;
    }
  } catch {
    // Redis indisponible : on ne bloque pas la requête pour ça
  }

  if (banned) {
    return next(new AppError('Compte banni ou suspendu', 403, 'ACCOUNT_BANNED'));
  }

  // Toute la suite du traitement de la requête (jusqu'à la réponse) se fait
  // avec le contexte RLS actif : app.current_user_id / app.user_role positionnés
  // sur la connexion utilisée par db.query() pour cette requête précise.
  await openRlsContextForRequest(decoded.id, decoded.role, req, res, next);
}

// Identifie l'utilisateur s'il est connecté, sans l'exiger (pages publiques).
export function optionalAuth(req, res, next) {
  return req.headers.authorization || req.cookies?.access_token ? authenticate(req, res, next) : next();
}
