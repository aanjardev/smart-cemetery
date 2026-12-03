import { Router, type Request } from 'express';
import type pg from 'pg';
import { getNavigationGraph } from './navigation.ts';
import { listCemeteries, searchGraves } from './public-repository.ts';
import { ApiError, getAvailability, getCemetery, getGrave, getPlots } from './public-service.ts';

function invalid(): never {
  throw new ApiError(400, 'VALIDATION_ERROR', 'Parameter request tidak valid.');
}

export function uuid(value: unknown): string {
  if (typeof value !== 'string' || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value)) invalid();
  return value;
}

function query(req: Request, extra: string[] = []) {
  const params = new URL(req.originalUrl, 'http://localhost').searchParams;
  for (const key of params.keys()) {
    if (!['page', 'limit', ...extra].includes(key) || params.getAll(key).length !== 1) invalid();
  }
  const pageString = params.get('page') ?? '1';
  const limitString = params.get('limit') ?? '20';
  if (!/^[1-9]\d*$/.test(pageString) || !/^[1-9]\d*$/.test(limitString)) invalid();
  const page = Number(pageString);
  const limit = Number(limitString);
  if (!Number.isSafeInteger(page) || limit > 100 || !Number.isSafeInteger(page * limit)) invalid();
  return { params, page, limit };
}

export function noQuery(req: Request) {
  if (new URL(req.originalUrl, 'http://localhost').search) invalid();
}

export function publicRoutes(pool: pg.Pool) {
  const router = Router();
  router.get('/cemeteries/:id/navigation-graph', async (req, res) => {
    noQuery(req);
    res.json(await getNavigationGraph(pool, uuid(req.params.id)));
  });
  router.get('/cemeteries', async (req, res) => {
    const { page, limit } = query(req);
    res.json(await listCemeteries(pool, { page, limit }));
  });
  router.get('/cemeteries/:id', async (req, res) => {
    noQuery(req);
    res.json(await getCemetery(pool, uuid(req.params.id)));
  });
  router.get('/cemeteries/:id/availability', async (req, res) => {
    noQuery(req);
    res.json(await getAvailability(pool, uuid(req.params.id)));
  });
  router.get('/blocks/:id/plots', async (req, res) => {
    const { page, limit } = query(req);
    res.json(await getPlots(pool, uuid(req.params.id), { page, limit }));
  });
  router.get('/search/graves', async (req, res) => {
    const { params, page, limit } = query(req, ['q', 'cemeteryId', 'blockId', 'plotNumber']);
    const q = (params.get('q') ?? '').trim();
    const plotNumber = (params.get('plotNumber') ?? '').trim();
    if (q.length > 100 || plotNumber.length > 50 || /[\u0000-\u001f\u007f]/.test(q + plotNumber)) invalid();
    const cemeteryId = params.get('cemeteryId') || undefined;
    const blockId = params.get('blockId') || undefined;
    if (cemeteryId) uuid(cemeteryId);
    if (blockId) uuid(blockId);
    res.json(await searchGraves(pool, { q, plotNumber, cemeteryId, blockId, page, limit }));
  });
  router.get('/graves/:id', async (req, res) => {
    noQuery(req);
    res.json(await getGrave(pool, uuid(req.params.id)));
  });
  return router;
}
