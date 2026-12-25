import express from 'express';
import { db } from '../config/database.js';
import { authenticate } from '../middleware/authenticate.js';

const TYPES = ['video', 'comment', 'user', 'product', 'live'];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const REASONS = 'SELECT enum_range(NULL::report_reason)::text[] AS list';

export async function createReport(reporterId, { contentType, contentId, reason, description } = {}) {
  const { rows: [{ list }] } = await db.query(REASONS);
  if (!TYPES.includes(contentType) || !UUID.test(String(contentId)) || !list.includes(reason))
    return { status: 400, body: { error: 'Signalement invalide', reasons: list } };
  await db.query(
    `INSERT INTO content_reports (reporter_id, content_type, content_id, reason, description)
     SELECT $1::uuid, $2::varchar, $3::uuid, $4::report_reason, $5::text
     WHERE NOT EXISTS (SELECT 1 FROM content_reports WHERE reporter_id = $1::uuid
       AND content_type = $2::varchar AND content_id = $3::uuid AND status = 'pending')`,
    [reporterId, contentType, contentId, reason, description ? String(description).slice(0, 500) : null]
  );
  return { status: 201, body: { success: true } };
}

const router = express.Router();
router.post('/', authenticate, async (req, res, next) => {
  try {
    const r = await createReport(req.user.id, req.body);
    res.status(r.status).json(r.body);
  } catch (err) { next(err); }
});
export default router;
