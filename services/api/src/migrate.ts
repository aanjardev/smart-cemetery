import pg from 'pg';
import { readConfig } from './config.ts';
import { applyMigrations, seedDemo } from './database.ts';

const client = new pg.Client({ connectionString: readConfig().databaseUrl,
  connectionTimeoutMillis: 5000 });
try {
  await client.connect();
  if (process.argv[2] === 'seed') await seedDemo(client, process.env.NODE_ENV);
  else await applyMigrations(client);
  console.log(process.argv[2] === 'seed' ? 'Seed selesai.' : 'Migration selesai.');
} catch (error) {
  console.error(JSON.stringify({ event: 'database_command_failed',
    code: (error as { code?: string }).code ?? 'DATABASE_COMMAND_FAILED',
    message: 'Periksa koneksi, NODE_ENV, izin extension, dan checksum migration.' }));
  process.exitCode = 1;
} finally {
  await client.end();
}
