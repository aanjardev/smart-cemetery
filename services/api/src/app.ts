import { randomUUID } from 'node:crypto';
import express, { type ErrorRequestHandler } from 'express';
import type pg from 'pg';
import { publicRoutes, noQuery } from './public-routes.ts';
import { ApiError } from './public-service.ts';
import { authenticate, type AuthConfig, type Identity } from './auth.ts';

export function createApp(checkDatabase: () => Promise<void>, pool?: pg.Pool, auth?: AuthConfig) {
  const app = express();
  app.disable('x-powered-by');
  app.use((_req, res, next) => {
    res.setHeader('X-Request-ID', randomUUID());
    res.setHeader('X-Content-Type-Options', 'nosniff');
    next();
  });
  app.use(express.json({ limit: '64kb' }));

  app.get('/health', (_req, res) => res.json({ status: 'ok' }));
  app.get('/ready', async (_req, res) => {
    try {
      await checkDatabase();
      res.json({ status: 'ready' });
    } catch {
      res.status(503).json({ error: {
        code: 'TEMPORARILY_UNAVAILABLE',
        message: 'Database belum siap.',
        details: {},
      } });
    }
  });

  if (pool) app.use('/api/v1', publicRoutes(pool));
  app.get('/auth/verified', (_req, res) => res.type('text').send('Email terverifikasi. Kembali ke aplikasi Smart Cemetery lalu login.'));
  if (pool) {
    app.get('/api/v1/me', authenticate(pool, auth), async (_req, res) => {
      noQuery(_req);
      const identity = res.locals.identity as Identity;
      const assignments = await pool.query(`SELECT a.cemetery_id AS "cemeteryId", c.name
        FROM cemetery_assignments a JOIN cemeteries c ON c.id=a.cemetery_id
        WHERE a.user_id=$1 AND a.is_active AND c.is_active ORDER BY c.name,c.id`, [identity.id]);
      res.json({ data: { ...identity, assignments: assignments.rows }, meta: {} });
    });
  }
  app.use((_req, res) => res.status(404).json({ error: {
    code: 'NOT_FOUND', message: 'Endpoint tidak ditemukan.', details: {},
  } }));
  const handleError: ErrorRequestHandler = (error, _req, res, _next) => {
    const unavailable = /^(08|57P0[123]|53300|ECONN|ETIMEDOUT|EHOSTUNREACH|ENETUNREACH|ENOTFOUND|EAI_AGAIN)/.test(error?.code ?? '')
      || ['Query read timeout', 'Connection terminated unexpectedly',
        'timeout exceeded when trying to connect'].includes(error?.message);
    const status = error instanceof ApiError ? error.status
      : error?.type === 'entity.too.large' ? 413
      : error?.type === 'entity.parse.failed' || error instanceof URIError ? 400 : unavailable ? 503 : 500;
    const code = error instanceof ApiError ? error.code
      : status === 413 ? 'FILE_TOO_LARGE' : status === 400 ? 'VALIDATION_ERROR'
      : status === 503 ? 'TEMPORARILY_UNAVAILABLE' : 'INTERNAL_ERROR';
    if (status === 500) console.error(JSON.stringify({
      request_id: res.getHeader('X-Request-ID'), code,
    }));
    res.status(status).json({ error: { code,
      message: error instanceof ApiError ? error.message
        : status === 500 ? 'Terjadi kesalahan server.'
        : status === 503 ? 'Database belum siap. Silakan coba lagi.' : 'Body request tidak valid.',
      details: {},
    } });
  };
  app.use(handleError);
  return app;
}
