import type pg from 'pg';
import { findCemetery } from './public-repository.ts';
import { ApiError } from './public-service.ts';

export async function getNavigationGraph(pool: pg.Pool, cemeteryId: string) {
  if (!await findCemetery(pool, cemeteryId)) {
    throw new ApiError(404, 'NOT_FOUND', 'Data tidak ditemukan.');
  }
  // One SQL statement keeps node/edge/access lists on the same database snapshot.
  const result = await pool.query(`WITH nodes AS (
    SELECT n.id, n.label, n.kind, ST_Y(n.location::geometry) AS latitude,
      ST_X(n.location::geometry) AS longitude
    FROM navigation_nodes n JOIN cemeteries c ON c.id=n.cemetery_id AND c.is_active
    WHERE n.cemetery_id=$1 AND n.is_active
  ), edges AS (
    SELECT e.id, e.from_node_id AS "fromNodeId", e.to_node_id AS "toNodeId",
      e.distance_meters AS "distanceMeters"
    FROM navigation_edges e JOIN nodes a ON a.id=e.from_node_id JOIN nodes b ON b.id=e.to_node_id
    WHERE e.cemetery_id=$1 AND e.is_active
  ), access AS (
    SELECT a.block_id AS "blockId", a.node_id AS "nodeId"
    FROM block_navigation_access a JOIN nodes n ON n.id=a.node_id
    JOIN blocks b ON b.id=a.block_id AND b.is_active
    JOIN zones z ON z.id=b.zone_id AND z.is_active
    WHERE a.cemetery_id=$1
  ) SELECT
    COALESCE((SELECT json_agg(n ORDER BY n.id) FROM nodes n),'[]') AS nodes,
    COALESCE((SELECT json_agg(e ORDER BY e.id) FROM edges e),'[]') AS edges,
    COALESCE((SELECT json_agg(a ORDER BY a."blockId") FROM access a),'[]') AS "blockAccess"`, [cemeteryId]);
  return { data: { cemeteryId, ...result.rows[0] }, meta: {} };
}
