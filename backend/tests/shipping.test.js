import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import 'dotenv/config';
import { db, withRlsContext, closeDB } from '../src/config/database.js';
import { markShipped, markDelivered } from '../src/commerce/escrowRelease.js';

if (!process.env.DATABASE_URL?.includes('/zova_test_money')) throw new Error('Base de test obligatoire');
after(() => closeDB());

test('seul le vendeur expedie, puis la livraison est enregistree', async () => {
  const run = Date.now().toString(36);
  const make = async (n) => (await db.query('INSERT INTO users (username,email) VALUES ($1,$2) RETURNING id',
    [`${n}_${run}`, `${n}_${run}@test.invalid`])).rows[0].id;
  const buyer = await make('sb'), seller = await make('ss');
  const { rows: [o] } = await db.query(`INSERT INTO orders (buyer_id,seller_id,order_number,subtotal,total_amount,currency_code,status)
    VALUES ($1,$2,$3,100,100,'XOF','paid') RETURNING id`, [buyer, seller, `S${run}`]);
  assert.equal((await withRlsContext(buyer, 'user', () => markShipped(o.id, buyer))).found, false);
  assert.equal((await withRlsContext(seller, 'user', () => markShipped(o.id, seller))).found, true);
  assert.equal((await withRlsContext(buyer, 'admin', () => markDelivered(o.id))).found, true);
});
