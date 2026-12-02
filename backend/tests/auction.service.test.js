import test from 'node:test';
import assert from 'node:assert/strict';

const { create } = await import('../src/auctions/auction.service.js');

test('auction.service.create rejette un prix de départ <= 0 ou non fini', async () => {
  await assert.rejects(
    () => create('seller-1', { productId: 'p-1', startingPrice: 0 }),
    /Prix de départ invalide/
  );
  await assert.rejects(
    () => create('seller-1', { productId: 'p-1', startingPrice: -10 }),
    /Prix de départ invalide/
  );
});

test('auction.service.create rejette un incrément minimum <= 0', async () => {
  await assert.rejects(
    () => create('seller-1', { productId: 'p-1', startingPrice: 100, minIncrement: 0 }),
    /Incrément minimum invalide/
  );
});

test('auction.service.create rejette une durée hors bornes (< 5 min ou > 10080 min)', async () => {
  await assert.rejects(
    () => create('seller-1', { productId: 'p-1', startingPrice: 100, minIncrement: 5, durationMinutes: 2 }),
    /Durée invalide/
  );
  await assert.rejects(
    () => create('seller-1', { productId: 'p-1', startingPrice: 100, minIncrement: 5, durationMinutes: 20000 }),
    /Durée invalide/
  );
});

