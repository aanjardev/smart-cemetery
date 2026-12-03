import assert from 'node:assert/strict';
import { test } from 'node:test';
import { once } from 'node:events';
import type pg from 'pg';
import { SignJWT } from 'jose';
import { requireAssignment, requireRole, verifyIdentity } from '../src/auth.ts';
import { createApp } from '../src/app.ts';

const config = { issuer: 'http://127.0.0.1:54321/auth/v1', audience: 'authenticated', secret: 'local-test-only-secret-with-at-least-32-characters' };
test('JWT pins signature, algorithm, issuer, audience, expiry and authenticated identity', async () => {
  const claims = { sub: '90000000-0000-4000-8000-000000000001', email: 'user@example.test', role: 'authenticated' };
  const sign = (payload = {}, options: { secret?: string; alg?: string; issuer?: string; audience?: string; expiry?: string } = {}) =>
    new SignJWT({ ...claims, ...payload }).setProtectedHeader({ alg: options.alg ?? 'HS256' })
      .setIssuedAt().setIssuer(options.issuer ?? config.issuer).setAudience(options.audience ?? config.audience)
      .setExpirationTime(options.expiry ?? '5m').sign(new TextEncoder().encode(options.secret ?? config.secret));
  assert.deepEqual(await verifyIdentity(await sign(), config), { id: claims.sub, email: claims.email });
  for (const token of [
    'not-a-token', await sign({}, { secret: 'forged-key-that-is-long-enough-for-a-test' }),
    await sign({}, { alg: 'HS384' }), await sign({}, { issuer: 'http://attacker.test/auth/v1' }),
    await sign({}, { audience: 'service_role' }), await sign({}, { expiry: '-1s' }),
    await sign({ role: 'service_role' }), await sign({ sub: 'invalid' }), await sign({ email: '' }),
  ]) await assert.rejects(verifyIdentity(token, config), { status: 401, code: 'UNAUTHORIZED' });
});

test('HTTP auth blocks invalid tokens before database, uses server role and sanitizes failures', async t => {
  const authId = '90000000-0000-4000-8000-000000000001';
  const cemetery = '10000000-0000-4000-8000-000000000001';
  let calls = 0;
  let fault: { code: string; message: string } | undefined;
  let assigned = true;
  let profile = { id: '91000000-0000-4000-8000-000000000001', authUserId: authId,
    email: 'user@example.test', fullName: 'User Demo', role: 'user', active: true };
  const pool = { query: async (sql: string, values: unknown[]) => {
    calls++;
    if (fault) throw fault;
    if (sql.startsWith('INSERT INTO users')) {
      assert.deepEqual(values, [authId, profile.email]);
      return { rows: [], rowCount: 0 };
    }
    if (sql.includes('FROM users WHERE auth_user_id')) return { rows: [{ ...profile }], rowCount: 1 };
    if (sql.includes('SELECT 1 FROM cemetery_assignments')) return { rows: [], rowCount: assigned ? 1 : 0 };
    if (sql.includes('FROM cemetery_assignments')) return { rows: [{ cemeteryId: cemetery, name: 'Demo Cemetery' }], rowCount: 1 };
    throw new Error('Unexpected query in auth test.');
  } } as unknown as pg.Pool;
  const server = createApp(async () => {}, pool, config).listen(0, '127.0.0.1');
  await once(server, 'listening');
  const address = server.address(); assert.ok(address && typeof address !== 'string');
  const base = `http://127.0.0.1:${address.port}/api/v1/me`;
  const token = await new SignJWT({ email: profile.email, role: 'authenticated', user_metadata: { role: 'admin' } })
    .setProtectedHeader({ alg: 'HS256' }).setSubject(authId).setIssuedAt().setIssuer(config.issuer)
    .setAudience(config.audience).setExpirationTime('5m').sign(new TextEncoder().encode(config.secret));
  const get = (authorization?: string, suffix = '') => fetch(`${base}${suffix}`, {
    headers: authorization ? { Authorization: authorization } : {},
  });
  try {
    for (const authorization of [undefined, 'Bearer invalid-token', `Basic ${token}`, `Bearer ${token},Bearer ${token}`]) {
      assert.equal((await get(authorization)).status, 401);
    }
    assert.equal(calls, 0);
    const response = await get(`Bearer ${token}`);
    assert.equal(response.status, 200);
    assert.ok(response.headers.get('x-request-id'));
    const result = await response.json();
    assert.deepEqual(result.meta, {});
    assert.equal(result.data.role, 'user');
    assert.deepEqual(Object.keys(result.data).sort(), ['assignments', 'authUserId', 'email', 'fullName', 'id', 'role']);
    assert.throws(() => requireRole(result.data, 'admin'), { status: 403 });
    profile = { ...profile, role: 'officer' };
    const officer = (await (await get(`Bearer ${token}`)).json()).data;
    await requireAssignment(pool, officer, cemetery);
    assigned = false;
    await assert.rejects(requireAssignment(pool, officer, cemetery), { status: 403 });
    assert.equal((await get(`Bearer ${token}`, '?role=admin')).status, 400);
    profile.active = false;
    assert.equal((await get(`Bearer ${token}`)).status, 403);
    profile.active = true;
    fault = { code: '23505', message: 'private fixture email details' };
    const duplicate = await get(`Bearer ${token}`);
    assert.equal(duplicate.status, 403);
    assert.ok(!(await duplicate.text()).includes(fault.message));
    fault = { code: 'ECONNREFUSED', message: 'private database password' };
    const unavailable = await get(`Bearer ${token}`);
    assert.equal(unavailable.status, 503);
    assert.ok(!(await unavailable.text()).includes(fault.message));
    const logged: unknown[][] = [];
    t.mock.method(console, 'error', (...args: unknown[]) => { logged.push(args); });
    fault = { code: 'UNKNOWN', message: 'private signing key and document URL' };
    const unknown = await get(`Bearer ${token}`);
    assert.equal(unknown.status, 500);
    assert.ok(!(await unknown.text()).includes(fault.message));
    assert.equal(logged.length, 1);
    const log = JSON.parse(logged[0]![0] as string);
    assert.deepEqual(Object.keys(log).sort(), ['code', 'request_id']);
    assert.equal(log.code, 'INTERNAL_ERROR');
    assert.ok(!JSON.stringify(logged).includes(token));
  } finally { await new Promise<void>(resolve => server.close(() => resolve())); }
});
