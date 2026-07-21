import { AppError } from '../core/errors/AppError.js';

export { AppError };

export function errorHandler(err, req, res, _next) {
  const status  = err.statusCode || err.status || 500;
  const message = err.isOperational ? err.message : 'Erreur interne';
  if (process.env.NODE_ENV === 'development') console.error(`[${status}]`, err.message);
  res.status(status).json({ success: false, error: { message, code: err.code || 'ERROR' } });
}

export function notFound(req, res) {
  res.status(404).json({ success: false, error: { message: `Route introuvable: ${req.method} ${req.path}` } });
}
