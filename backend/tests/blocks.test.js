import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import 'dotenv/config';
import { db, withRlsContext, closeDB } from '../src/config/database.js';
import { withoutBlocked } from '../src/videos/videos.repository.js';

if (!process.env.DATABASE_URL?.includes('/zova_test_money')) throw new Error('Base de test obligatoire');
after(() => closeDB());

test('les videos d un compte bloque disparaissent', async () => {
  const make = async (n) => {
    const name = `${n}_${Date.now().toString(36)}`;
    return (await db.query('INSERT INTO users (username,email) VALUES ($1,$2) RETURNING id', [name, `${name}@test.invalid`])).rows[0].id;
  };
  const me = await make('me'), other = await make('bad'), ok = await make('ok');
  await db.query('INSERT INTO blocks (blocker_id, blocked_id) VALUES ($1,$2)', [me, other]);
  const out = await withRlsContext(me, 'user', () => withoutBlocked(me, [{ creator_id: other }, { creator: { id: other } }, { creator_id: ok }]));
  assert.deepEqual(out, [{ creator_id: ok }]);
});
