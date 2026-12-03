import assert from 'node:assert/strict';
import { mkdtemp, readFile, readdir, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve, sep } from 'node:path';
import { pathToFileURL } from 'node:url';
import { test } from 'node:test';
import { parseEnv } from 'node:util';
import { checkDiskSpace, configureLocal } from './supabase-local.mjs';

test('Supabase start requires disk headroom before any download', () => {
  assert.throws(() => checkDiskSpace(515n * 1024n ** 2n), /minimal 8 GiB/);
  assert.throws(() => checkDiskSpace(8n * 1024n ** 3n - 1n), /minimal 8 GiB/);
  checkDiskSpace(8n * 1024n ** 3n);
});

test('configure preserves env, rejects unsafe input and writes only public mobile configuration', async () => {
  const prefix = join(tmpdir(), 'smart-cemetery-setup-test-');
  const directory = await mkdtemp(prefix);
  const base = pathToFileURL(`${directory}${sep}`);
  const envFile = new URL('.env', base);
  const original = '# preserve this comment\nDATABASE_URL=postgresql://unchanged/local\nJWT_SECRET=old\n';
  const status = { API_URL: 'http://127.0.0.1:54321', ANON_KEY: 'test-public-key',
    SERVICE_ROLE_KEY: 'test-private-service-role-key', JWT_SECRET: 'test-secret-with-at-least-32-characters#quoted' };
  try {
    await writeFile(envFile, original);
    for (const invalid of [
      { ...status, SERVICE_ROLE_KEY: '' }, { ...status, JWT_SECRET: 'line\nbreak' },
      { ...status, JWT_SECRET: 'short' }, { ...status, API_URL: 'https://cloud.example.test' },
      { ...status, API_URL: 'http://user:pass@127.0.0.1:54321' },
      { ...status, API_URL: 'http://127.0.0.1:54321?key=private' },
    ]) {
      await assert.rejects(configureLocal(invalid, base));
      assert.equal(await readFile(envFile, 'utf8'), original);
      assert.deepEqual(await readdir(directory), ['.env']);
    }
    await configureLocal(status, base);
    await configureLocal(status, base);
    const updated = await readFile(envFile, 'utf8');
    assert.ok(updated.startsWith('# preserve this comment\n'));
    assert.equal(parseEnv(updated).DATABASE_URL, 'postgresql://unchanged/local');
    assert.equal(parseEnv(updated).JWT_SECRET, status.JWT_SECRET);
    assert.equal(updated.match(/^JWT_SECRET=/gm).length, 1);
    const mobileText = await readFile(new URL('.local/mobile-emulator.json', base), 'utf8');
    assert.deepEqual(JSON.parse(mobileText), { SUPABASE_URL: 'http://10.0.2.2:54321',
      SUPABASE_ANON_KEY: status.ANON_KEY, API_BASE_URL: 'http://10.0.2.2:3000/api/v1' });
    assert.ok(!mobileText.includes(status.SERVICE_ROLE_KEY));
    assert.ok(!mobileText.includes(status.JWT_SECRET));
    assert.deepEqual((await readdir(directory)).sort(), ['.env', '.local']);
    assert.deepEqual(await readdir(new URL('.local/', base)), ['mobile-emulator.json']);
    const ambiguous = `${updated}JWT_SECRET=duplicate\n`;
    await writeFile(envFile, ambiguous);
    await assert.rejects(configureLocal(status, base), /ambigu/);
    assert.equal(await readFile(envFile, 'utf8'), ambiguous);
  } finally {
    if (!resolve(directory).startsWith(resolve(prefix))) throw new Error('Unexpected test directory.');
    await rm(directory, { recursive: true });
  }
});
