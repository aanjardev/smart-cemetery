import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import { test } from 'node:test';
import { SignJWT } from 'jose';
import pg from 'pg';
import { createApp } from '../src/app.ts';
import { readConfig } from '../src/config.ts';
import { applyMigrations, seedDemo } from '../src/database.ts';
import { requireAssignment, requireRole, type Identity } from '../src/auth.ts';

test('profiles and scope use server database, on isolated PostGIS database', { timeout: 120000 }, async () => {
  const databaseUrl = new URL(readConfig().databaseUrl);
  const admin = new pg.Client({ connectionString: databaseUrl.href });
  const name = `smart_cemetery_test_${randomBytes(6).toString('hex')}`;
  await admin.connect();
  await admin.query(`CREATE DATABASE "${name}"`);
  databaseUrl.pathname = `/${name}`;
  const pool = new pg.Pool({ connectionString: databaseUrl.href });
  const client = await pool.connect();
  const config = { issuer: 'http://127.0.0.1:54321/auth/v1', audience: 'authenticated', secret: 'isolated-auth-test-only-secret-with-32-characters' };
  let server: ReturnType<ReturnType<typeof createApp>['listen']> | undefined;
  try {
    await applyMigrations(client); await applyMigrations(client); await seedDemo(client, 'development');
    server = createApp(async () => {}, pool, config).listen(0, '127.0.0.1');
    await once(server, 'listening');
    const address = server.address(); assert.ok(address && typeof address !== 'string');
    const base = `http://127.0.0.1:${address.port}/api/v1`;
    const token = await new SignJWT({ email: 'real-login@example.test', role: 'authenticated', user_metadata: { role: 'admin' } })
      .setProtectedHeader({ alg: 'HS256' }).setSubject('90000000-0000-4000-8000-000000000001')
      .setIssuedAt().setExpirationTime('5m').setIssuer(config.issuer).setAudience(config.audience)
      .sign(new TextEncoder().encode(config.secret));
    const me = () => fetch(`${base}/me`, { headers: { Authorization: `Bearer ${token}` } });
    assert.equal((await fetch(`${base}/me`)).status, 401);
    assert.equal((await fetch(`${base}/cemeteries`)).status, 200);
    const response = await me(); assert.equal(response.status, 200);
    const profile = (await response.json()).data as Identity;
    assert.equal(profile.role, 'user');
    assert.equal((await me()).status, 200);
    assert.equal((await client.query('SELECT count(*)::int AS n FROM users WHERE auth_user_id IS NOT NULL')).rows[0].n, 1);
    assert.throws(() => requireRole(profile, 'admin'), { status: 403 });
    const cemetery = '10000000-0000-4000-8000-000000000001';
    const officer: Identity = { ...profile, role: 'officer' };
    await assert.rejects(requireAssignment(pool, officer, cemetery), { status: 403 });
    await client.query('INSERT INTO cemetery_assignments(user_id,cemetery_id) VALUES ($1,$2)', [profile.id, cemetery]);
    await requireAssignment(pool, officer, cemetery);
    await assert.rejects(requireAssignment(pool, officer, '90000000-0000-4000-8000-000000000099'), { status: 403 });
    await client.query('UPDATE cemetery_assignments SET is_active=false WHERE user_id=$1', [profile.id]);
    await assert.rejects(requireAssignment(pool, officer, cemetery), { status: 403 });
    await client.query("UPDATE users SET role='admin' WHERE id=$1", [profile.id]);
    assert.equal((await (await me()).json()).data.role, 'admin');
    await client.query('UPDATE users SET is_active=false WHERE id=$1', [profile.id]);
    assert.equal((await me()).status, 403);
    assert.equal((await client.query('SELECT count(*)::int AS n FROM users WHERE auth_user_id IS NULL')).rows[0].n, 3);
  } finally {
    if (server) await new Promise<void>(resolve => server!.close(() => resolve()));
    client.release(); await pool.end();
    await admin.query(`DROP DATABASE "${name}" WITH (FORCE)`); await admin.end();
  }
});
