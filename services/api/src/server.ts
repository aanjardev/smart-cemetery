import pg from 'pg';
import { createApp } from './app.ts';
import { readConfig } from './config.ts';

const config = readConfig();
const pool = new pg.Pool({ connectionString: config.databaseUrl,
  max: 10, connectionTimeoutMillis: 3000, query_timeout: 3000 });
pool.on('error', () => console.error(JSON.stringify({ code: 'DATABASE_CONNECTION_ERROR' })));
const server = createApp(async () => {
  await pool.query('SELECT PostGIS_Version() FROM graves LIMIT 0');
}, pool, config.auth).listen(config.port, '0.0.0.0', () => {
  console.log(JSON.stringify({ event: 'listening', port: config.port }));
});

function shutdown() {
  const timer = setTimeout(() => process.exit(1), 10000);
  timer.unref();
  server.close(() => {
    pool.end().then(() => process.exit(0), () => process.exit(1));
  });
}
process.once('SIGINT', shutdown);
process.once('SIGTERM', shutdown);
