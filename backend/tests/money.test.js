import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import 'dotenv/config';
import { db, withRlsContext, closeDB } from '../src/config/database.js';
import { releaseByBuyer } from '../src/commerce/escrowRelease.js';
import { requestWithdrawal } from '../src/wallet/wallet.service.js';
import { processGiftTransaction } from '../src/live/live.repository.js';

for (const u of [process.env.DATABASE_URL, process.env.DATABASE_APP_URL])
  if (!u?.includes('/zova_test_money')) throw new Error('Base de test obligatoire');

const one = async (sql, p) => (await db.query(sql, p)).rows[0];
const run = Date.now().toString(36);
const user = async (n) => (await one('INSERT INTO users (username,email) VALUES ($1,$2) RETURNING id', [`t_${n}_${run}`, `t_${n}_${run}@test.invalid`])).id;
const wallet = (id) => one(`SELECT balance::float8 AS b, pending_balance::float8 AS p FROM wallet_balances WHERE user_id=$1 AND currency='XOF'`, [id]);
let buyer, seller;
after(() => closeDB());

test('sequestre : paye le vendeur une seule fois', async () => {
  buyer = await user('b'); seller = await user('s');
  const order = (await one(`INSERT INTO orders (buyer_id,seller_id,order_number,subtotal,total_amount,currency_code)
    VALUES ($1,$2,$3,10000,10000,'XOF') RETURNING id`, [buyer, seller, `T${run}`.slice(0, 20)])).id;
  await db.query('INSERT INTO escrow_holds (order_id,buyer_id,seller_id,amount) VALUES ($1,$2,$3,10000)', [order, buyer, seller]);
  await withRlsContext(buyer, 'user', () => releaseByBuyer(order, buyer));
  await withRlsContext(buyer, 'user', () => releaseByBuyer(order, buyer));
  assert.equal((await wallet(seller)).b, 9500);
});

test('retraits simultanes : un seul passe', async () => {
  const { type } = await one(`SELECT e.enumlabel AS type FROM pg_enum e JOIN pg_type t ON t.oid=e.enumtypid
    JOIN information_schema.columns c ON c.udt_name=t.typname
    WHERE c.table_name='payment_methods' AND c.column_name='type' ORDER BY (e.enumlabel LIKE '%mobile%') DESC LIMIT 1`);
  const ask = (k) => withRlsContext(seller, 'user', () => requestWithdrawal(seller,
    { amount: 6000, method: { type, mobile_number: '+22900000000' }, idempotencyKey: `${k}-${run}` }));
  const r = await Promise.allSettled([ask('a'), ask('b')]);
  assert.equal(r.filter((x) => x.status === 'fulfilled').length, 1, String(r.find((x) => x.reason)?.reason));
  assert.equal((await wallet(seller)).b, 3500);
  assert.equal((await one('SELECT count(*)::int AS n FROM payouts WHERE creator_id=$1', [seller])).n, 1);
});

test('cadeau : debite les pieces et credite le createur', async () => {
  const fan = await user('f'), creator = await user('c');
  await db.query('INSERT INTO coin_balances (user_id,balance) VALUES ($1,100)', [fan]);
  const stream = (await one(`INSERT INTO live_streams (creator_id,title,stream_key,status)
    VALUES ($1,'test',$2,'live') RETURNING id`, [creator, `k_${run}`])).id;
  const gift = (await one(`SELECT id FROM virtual_gifts WHERE coin_cost=5`)).id;
  await withRlsContext(fan, 'user', () => processGiftTransaction({ streamId: stream, senderId: fan, recipientId: creator,
    giftId: gift, quantity: 2, totalCoins: 10, creatorEarnings: 28, systemMessage: 'test', systemMetadata: {} }));
  assert.equal((await one('SELECT balance::int AS b FROM coin_balances WHERE user_id=$1', [fan])).b, 90);
  assert.equal((await wallet(creator)).p, 28);
});

test('idempotence : deux requetes simultanees, une seule execution', async () => {
  const { requireIdempotency } = await import('../src/middleware/idempotency.js');
  const id = await user('i'); let runs = 0;
  const call = () => new Promise((done, fail) => {
    const req = { headers: { 'idempotency-key': `key-${run}` }, user: { id }, method: 'POST', originalUrl: '/x' };
    const res = { statusCode: 200, status(c) { this.statusCode = c; return this; }, json() { done(this.statusCode); return this; } };
    requireIdempotency(req, res, (e) => { if (e) return fail(e); runs++; setTimeout(() => res.json({ ok: true }), 50); });
  });
  assert.deepEqual((await Promise.all([call(), call()])).sort(), [200, 409]);
  assert.equal(await call(), 200);
  assert.equal(runs, 1);
});
