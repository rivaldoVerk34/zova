import test from 'node:test';
import assert from 'node:assert/strict';

process.env.JWT_PRIVATE_KEY = process.env.JWT_PRIVATE_KEY || 'test_access_secret_32_bytes_minimum_key';
process.env.JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'test_refresh_secret_32_bytes_minimum_key';

const { generateTokens, verifyAccessToken, verifyRefreshToken } = await import('../src/auth/auth.tokens.js');

test('generateTokens et verifyAccessToken/verifyRefreshToken fonctionnent et isolent les secrets', () => {
  const user = { id: 'usr-123', role: 'user', username: 'alice' };
  const { accessToken, refreshToken } = generateTokens(user);

  const decodedAccess = verifyAccessToken(accessToken);
  assert.equal(decodedAccess.id, 'usr-123');
  assert.equal(decodedAccess.role, 'user');
  assert.equal(decodedAccess.username, 'alice');

  const decodedRefresh = verifyRefreshToken(refreshToken);
  assert.equal(decodedRefresh.id, 'usr-123');
  assert.equal(decodedRefresh.type, 'refresh');

  // Un refresh token ne doit pas passer verifyAccessToken
  assert.throws(() => verifyAccessToken(refreshToken));
  // Un access token ne doit pas passer verifyRefreshToken
  assert.throws(() => verifyRefreshToken(accessToken));
});

