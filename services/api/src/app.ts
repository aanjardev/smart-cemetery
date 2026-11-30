import { randomUUID } from 'node:crypto';
import express, { type ErrorRequestHandler } from 'express';

export function createApp(checkDatabase: () => Promise<void>) {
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

  // ponytail: bootstrap hanya health/readiness; tambah domain route di /api/v1 pada tahap 1.
  app.use((_req, res) => res.status(404).json({ error: {
    code: 'NOT_FOUND', message: 'Endpoint tidak ditemukan.', details: {},
  } }));
  const handleError: ErrorRequestHandler = (error, _req, res, _next) => {
    const status = error?.type === 'entity.too.large' ? 413
      : error?.type === 'entity.parse.failed' ? 400 : 500;
    const code = status === 413 ? 'FILE_TOO_LARGE'
      : status === 400 ? 'VALIDATION_ERROR' : 'INTERNAL_ERROR';
    if (status === 500) console.error(JSON.stringify({
      request_id: res.getHeader('X-Request-ID'), code,
    }));
    res.status(status).json({ error: { code,
      message: status === 500 ? 'Terjadi kesalahan server.' : 'Body request tidak valid.',
      details: {},
    } });
  };
  app.use(handleError);
  return app;
}
