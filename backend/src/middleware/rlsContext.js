import { withRlsContext } from '../config/database.js';

/**
 * Active le contexte PostgreSQL RLS (`app.current_user_id` & `app.user_role`)
 * lorsque `ENABLE_RLS=true` est configuré.
 */
export function rlsContextMiddleware(req, res, next) {
  if (process.env.ENABLE_RLS !== 'true' || !req.user?.id) {
    return next();
  }

  withRlsContext(req.user.id, req.user.role || 'user', () =>
    new Promise((resolve, reject) => {
      res.on('finish', resolve);
      res.on('close', resolve);
      next();
      // Si next(err) est appelé, Express gère la réponse et déclenche finish
    })
  ).catch(next);
}
