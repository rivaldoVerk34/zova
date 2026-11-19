import { AppError } from './errorHandler.js';

/**
 * À utiliser après `authenticate`. Vérifie que req.user.role fait partie des rôles autorisés.
 * Usage : router.post('/admin/...', authenticate, requireRole('admin', 'superadmin'), handler)
 */
export function requireRole(...allowedRoles) {
  return (req, _res, next) => {
    if (!req.user?.role || !allowedRoles.includes(req.user.role)) {
      return next(new AppError('Accès refusé : privilèges insuffisants', 403, 'FORBIDDEN'));
    }
    next();
  };
}
