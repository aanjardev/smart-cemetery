import assert from 'node:assert/strict';
import { once } from 'node:events';
import { test } from 'node:test';
import { createApp } from '../src/app.ts';
import { readConfig } from '../src/config.ts';

test('bootstrap validates config and handles health, readiness, and invalid requests', async () => {
  const databaseUrl = 'postgresql://localhost/demo';
  assert.equal(readConfig({ DATABASE_URL: databaseUrl }).port, 3000);
  for (const port of ['0', '65536', 'abc', '1.5']) {
    assert.throws(() => readConfig({ DATABASE_URL: databaseUrl, PORT: port }));
  }
  assert.throws(() => readConfig({}));
  assert.throws(() => readConfig({ DATABASE_URL: 'https://localhost' }));
  let databaseReady = true;
  const server = createApp(async () => {
    if (!databaseReady) throw new Error('private connection details');
  }).listen(0, '127.0.0.1');
  try {
    await once(server, 'listening');
    const address = server.address();
    assert.ok(address && typeof address !== 'string');
    const baseUrl = `http://127.0.0.1:${address.port}`;
    const health = await fetch(`${baseUrl}/health`);
    assert.equal(health.status, 200);
    assert.match(health.headers.get('x-request-id')!, /^[\da-f-]{36}$/);
    assert.deepEqual(await health.json(), { status: 'ok' });
    assert.equal((await fetch(`${baseUrl}/ready`)).status, 200);
    databaseReady = false;
    const unavailable = await fetch(`${baseUrl}/ready`);
    assert.equal(unavailable.status, 503);
    assert.equal((await unavailable.json()).error.code, 'TEMPORARILY_UNAVAILABLE');
    assert.equal((await fetch(`${baseUrl}/api/v1/cemeteries`)).status, 404);
    const malformed = await fetch(`${baseUrl}/health`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{',
    });
    assert.equal(malformed.status, 400);
    assert.equal((await malformed.json()).error.code, 'VALIDATION_ERROR');
    const oversized = await fetch(`${baseUrl}/health`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ value: 'x'.repeat(70000) }),
    });
    assert.equal(oversized.status, 413);
  } finally {
    await new Promise<void>(resolve => server.close(() => resolve()));
  }
});
