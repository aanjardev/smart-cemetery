import type pg from 'pg';
import * as repository from './public-repository.ts';

export class ApiError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function requireFound<T>(value: T | undefined): T {
  if (!value) throw new ApiError(404, 'NOT_FOUND', 'Data tidak ditemukan.');
  return value;
}

export async function getCemetery(pool: pg.Pool, id: string) {
  const cemetery = requireFound(await repository.findCemetery(pool, id));
  const zones = await repository.listZones(pool, id);
  const blocks = await repository.listBlocks(pool, id);
  return { data: { ...cemetery, zones: zones.map(zone => ({ ...zone,
    blocks: blocks.filter(block => block.zoneId === zone.id).map(({ zoneId: _, ...block }) => block),
  })) }, meta: {} };
}

export async function getAvailability(pool: pg.Pool, id: string) {
  requireFound(await repository.findCemetery(pool, id));
  return { data: { cemeteryId: id, blocks: await repository.availability(pool, id) }, meta: {} };
}

export async function getPlots(pool: pg.Pool, id: string, page: repository.Page) {
  requireFound(await repository.findBlock(pool, id));
  return repository.listPlots(pool, id, page);
}

export async function getGrave(pool: pg.Pool, id: string) {
  return { data: requireFound(await repository.findGrave(pool, id)), meta: {} };
}
