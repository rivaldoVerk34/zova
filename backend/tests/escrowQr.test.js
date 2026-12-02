import test from 'node:test';
import assert from 'node:assert/strict';

process.env.QR_HMAC_SECRET = process.env.QR_HMAC_SECRET || 'test_qr_hmac_secret_32_bytes_key';

const { verifyAndReleaseEscrowQr } = await import('../src/commerce/escrowQr.service.js');

test('verifyAndReleaseEscrowQr rejette un token QR vide', async () => {
  await assert.rejects(
    () => verifyAndReleaseEscrowQr('', 'buyer-1'),
    /Token QR requis/
  );
});

