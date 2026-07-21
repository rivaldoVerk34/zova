import jwt from 'jsonwebtoken';
import { AppError } from './errorHandler.js';
export function authenticate(req, _res, next) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer '))
    return next(new AppError('Token manquant', 401, 'MISSING_TOKEN'));
  try {
    req.user = jwt.verify(header.slice(7), process.env.JWT_PRIVATE_KEY, { algorithms: ['HS256'] });
    next();
  } catch {
    next(new AppError('Token invalide', 401, 'INVALID_TOKEN'));
  }
}
