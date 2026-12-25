import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import 'dotenv/config';
import { db, withRlsContext, closeDB } from '../src/config/database.js';
import { createReport } from '../src/routes/reports.js';

if (!process.env.DATABASE_URL?.includes('/zova_test_money')) throw new Error('Base de test obligatoire');
after(() => closeDB());

test('signalement : enregistre une fois, puis compte anonymisable', async () => {
  const n = `r_${Date.now().toString(36)}`;
  const { rows: [u] } = await db.query('INSERT INTO users (username,email) VALUES ($1,$2) RETURNING id', [n, `${n}@test.invalid`]);
  const { rows: [{ r }] } = await db.query('SELECT (enum_range(NULL::report_reason))[1]::text AS r');
  const send = () => withRlsContext(u.id, 'user', () => createReport(u.id, { contentType: 'video', contentId: u.id, reason: r }));
  assert.equal((await send()).status, 201);
  await send();
  assert.equal((await db.query('SELECT 1 FROM content_reports WHERE reporter_id=$1', [u.id])).rowCount, 1);
  await db.query(`UPDATE users SET email='deleted+' || id || '@deleted.invalid', phone_number=NULL WHERE id=$1`, [u.id]);
});
