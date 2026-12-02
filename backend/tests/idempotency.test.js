import test from 'node:test';
import assert from 'node:assert/strict';

const { requireIdempotency } = await import('../src/middleware/idempotency.js');

test('requireIdempotency laisse passer sans bloquer si Idempotency-Key est absent ou trop court', () => {
  let nextCalled = false;
  const req = { headers: {} };
  const res = {};
  requireIdempotency(req, res, () => {
    nextCalled = true;
  });
  assert.equal(nextCalled, true);

  let shortNextCalled = false;
  requireIdempotency({ headers: { 'idempotency-key': 'abc' } }, res, () => {
    shortNextCalled = true;
  });
  assert.equal(shortNextCalled, true);
});

