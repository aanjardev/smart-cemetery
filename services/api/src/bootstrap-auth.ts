import pg from 'pg';
import { readConfig } from './config.ts';

if (process.env.NODE_ENV !== 'development') throw new Error('Bootstrap Auth hanya untuk development.');
const mode = process.argv[2];
if (!['admin', 'demo'].includes(mode ?? '')) throw new Error('Pilih mode admin atau demo.');
const origin = new URL(process.env.SUPABASE_URL ?? '');
if (!['localhost', '127.0.0.1'].includes(origin.hostname)) throw new Error('Bootstrap hanya ke Supabase lokal.');
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!key) throw new Error('SUPABASE_SERVICE_ROLE_KEY belum dikonfigurasi.');
const headers = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };
const pool = new pg.Pool({ connectionString: readConfig().databaseUrl });
async function auth(path: string, method = 'GET', body?: object) {
  const response = await fetch(new URL(`auth/v1/admin/${path}`, `${origin.href.replace(/\/$/, '')}/`), {
    method, headers, body: body ? JSON.stringify(body) : undefined, signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error(`Supabase admin gagal (HTTP ${response.status}); detail sensitif tidak dicetak.`);
  return response.json();
}
try {
  const accounts = mode === 'demo' ? ['user', 'officer', 'admin'].map(role => ({
    role, email: `${role}@smart-cemetery.test`, password: process.env.DEMO_PASSWORD,
  })) : [{ role: 'admin', email: process.env.BOOTSTRAP_ADMIN_EMAIL, password: process.env.BOOTSTRAP_ADMIN_PASSWORD }];
  if (accounts.some(a => !a.email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(a.email) || !a.password || a.password.length < 12)) {
    throw new Error('Email/password bootstrap wajib. Password minimal 12 karakter; simpan hanya di .env lokal.');
  }
  const cemetery = process.env.DEMO_CEMETERY_ID ?? '10000000-0000-4000-8000-000000000001';
  const users: { id: string; email: string }[] = [];
  for (let page = 1; ; page++) {
    const batch = (await auth(`users?page=${page}&per_page=100`)).users;
    if (!Array.isArray(batch)) throw new Error('Respons Auth admin tidak valid.');
    users.push(...batch);
    if (batch.length < 100) break;
  }
  for (const account of accounts) {
    const user = users.find(u => u.email.toLowerCase() === account.email!.toLowerCase()) ?? await auth('users', 'POST', {
      email: account.email, password: account.password, email_confirm: true,
    });
    if (typeof user.id !== 'string') throw new Error('Auth user ID tidak valid.');
    await pool.query(`INSERT INTO users(auth_user_id,email,full_name,role) VALUES ($1,$2,$2,$3)
      ON CONFLICT(auth_user_id) DO UPDATE SET role=EXCLUDED.role, updated_at=now()`, [user.id, account.email, account.role]);
    if (account.role !== 'user') await pool.query(`INSERT INTO cemetery_assignments(user_id,cemetery_id)
      SELECT id,$2 FROM users WHERE auth_user_id=$1 ON CONFLICT DO NOTHING`, [user.id, cemetery]);
    console.log(`Akun ${account.role} siap: ${account.email}. Password akun yang sudah ada dipertahankan.`);
  }
} finally { await pool.end(); }
