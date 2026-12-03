import { spawn, execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdir, open, readFile, rename, statfs, unlink } from 'node:fs/promises';
import { parseEnv } from 'node:util';
import { basename, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const cli = fileURLToPath(new URL('../node_modules/supabase/dist/supabase.js', import.meta.url));
export function checkDiskSpace(availableBytes) {
  if (availableBytes < 8n * 1024n ** 3n) {
    throw new Error(`Ruang disk kurang: ${availableBytes / 1024n ** 2n} MiB tersedia; minimal 8 GiB sebelum memulai Supabase. Tidak ada unduhan/container yang dimulai.`);
  }
}

async function atomicWrite(target, contents) {
  const temporary = new URL(`${basename(fileURLToPath(target))}.auth-${randomUUID()}.tmp`, target);
  let handle;
  try {
    handle = await open(temporary, 'wx', 0o600);
    await handle.writeFile(contents, 'utf8');
    await handle.sync();
    await handle.close(); handle = undefined;
    await rename(temporary, target);
  } finally {
    if (handle) await handle.close();
    await unlink(temporary).catch(error => { if (error.code !== 'ENOENT') throw error; });
  }
}

export async function configureLocal(status, directory) {
  const values = {
    SUPABASE_URL: status.API_URL, SUPABASE_ANON_KEY: status.ANON_KEY,
    SUPABASE_SERVICE_ROLE_KEY: status.SERVICE_ROLE_KEY,
    JWT_SECRET: status.JWT_SECRET, JWT_ISSUER: 'http://127.0.0.1:54321/auth/v1', JWT_AUDIENCE: 'authenticated',
  };
  if (Object.values(values).some(v => typeof v !== 'string' || !v || /[\r\n]/.test(v))) {
    throw new Error('Status CLI tidak memuat konfigurasi JWT lokal yang diharapkan. Tidak ada env yang diubah.');
  }
  const origin = new URL(values.SUPABASE_URL);
  if (!['127.0.0.1', 'localhost'].includes(origin.hostname) || origin.protocol !== 'http:' ||
      origin.port !== '54321' || origin.username || origin.password || origin.search || origin.hash ||
      !['', '/'].includes(origin.pathname) || values.JWT_SECRET.length < 32) {
    throw new Error('Konfigurasi hanya menerima Supabase lokal port 54321 dan JWT secret minimal 32 karakter. Tidak ada env yang diubah.');
  }
  const envFile = new URL('.env', directory);
  let text = await readFile(envFile, 'utf8');
  for (const [key, value] of Object.entries(values)) {
    const line = `${key}=${JSON.stringify(value)}`;
    const pattern = new RegExp(`^${key}=.*$`, 'm');
    text = pattern.test(text) ? text.replace(pattern, () => line) : `${text.trimEnd()}\n${line}\n`;
  }
  const parsed = parseEnv(text);
  if (Object.entries(values).some(([key, value]) => parsed[key] !== value)) {
    throw new Error('Konfigurasi env ambigu atau tidak dapat dibaca kembali. Tidak ada env yang diubah.');
  }
  const mobile = { SUPABASE_URL: 'http://10.0.2.2:54321', SUPABASE_ANON_KEY: values.SUPABASE_ANON_KEY,
    API_BASE_URL: 'http://10.0.2.2:3000/api/v1' };
  await mkdir(new URL('.local/', directory), { recursive: true });
  await atomicWrite(envFile, text);
  await atomicWrite(new URL('.local/mobile-emulator.json', directory), JSON.stringify(mobile, null, 2));
}

async function main() {
  const action = process.argv[2];
  if (!['start', 'stop', 'configure'].includes(action)) throw new Error('Gunakan start, stop, atau configure.');
  if (action === 'configure') {
    let status;
    try { status = JSON.parse(execFileSync(process.execPath, [cli, 'status', '-o', 'json'], { cwd: root, stdio: ['ignore', 'pipe', 'ignore'] })); }
    catch { throw new Error('Supabase lokal belum berjalan. Jalankan npm run auth:start.'); }
    await configureLocal(status, new URL('../', import.meta.url));
    console.log('Konfigurasi lokal tersimpan di .env dan .local/mobile-emulator.json. Secret tidak dicetak.');
  } else {
    if (action === 'start') {
      // ponytail: cek volume workspace; cek volume Docker juga jika lokasi datanya dipindahkan.
      const disk = await statfs(root, { bigint: true });
      checkDiskSpace(disk.bavail * disk.bsize);
    }
    await mkdir(new URL('../.local/', import.meta.url), { recursive: true });
    const log = await open(new URL(`../.local/supabase-${action}.log`, import.meta.url), 'w');
    const args = action === 'start' ? ['start', '--exclude', 'realtime,imgproxy,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor'] : ['stop'];
    const child = spawn(process.execPath, [cli, ...args], { cwd: root, stdio: ['ignore', log.fd, log.fd] });
    const code = await new Promise((resolve, reject) => { child.on('error', reject); child.on('exit', resolve); });
    await log.close();
    if (code !== 0) {
      console.error(`Supabase ${action} gagal. Periksa .local/supabase-${action}.log (berkas privat).`);
      process.exitCode = 1;
    } else console.log(`Supabase lokal ${action} selesai. Volume dipertahankan.`);
  }
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) {
  await main().catch(error => { console.error(error.message); process.exitCode = 1; });
}
