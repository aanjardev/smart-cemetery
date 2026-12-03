import type pg from 'pg';

export type Page = { page: number; limit: number };
export type Search = Page & { q: string; cemeteryId?: string; blockId?: string; plotNumber: string };
const cemeteryColumns = `c.id, c.name, c.address,
  ST_Y(c.location::geometry) AS latitude, ST_X(c.location::geometry) AS longitude`;
const visibleBlock = `FROM blocks b JOIN zones z ON z.id=b.zone_id
  JOIN cemeteries c ON c.id=z.cemetery_id
  WHERE b.id=$1 AND b.is_active AND z.is_active AND c.is_active`;
const graveFrom = `FROM graves g JOIN plots p ON p.id=g.plot_id
  JOIN blocks b ON b.id=p.block_id JOIN zones z ON z.id=b.zone_id
  JOIN cemeteries c ON c.id=z.cemetery_id`;
const visibleGrave = `g.is_active AND g.visibility='PUBLIC' AND b.is_active AND z.is_active AND c.is_active`;
const graveColumns = `g.id, g.deceased_name AS "deceasedName", to_char(g.burial_date, 'YYYY-MM-DD') AS "burialDate",
  json_build_object('id', c.id, 'name', c.name) AS cemetery,
  json_build_object('id', z.id, 'name', z.name) AS zone,
  json_build_object('id', b.id, 'code', b.code, 'name', b.name) AS block,
  json_build_object('id', p.id, 'plotNumber', p.plot_number,
    'latitude', ST_Y(p.location::geometry), 'longitude', ST_X(p.location::geometry)) AS plot`;

export async function listCemeteries(pool: pg.Pool, page: Page) {
  const count = await pool.query('SELECT count(*)::integer AS total FROM cemeteries WHERE is_active');
  const result = await pool.query(`SELECT ${cemeteryColumns} FROM cemeteries c
    WHERE c.is_active ORDER BY c.name, c.id LIMIT $1 OFFSET $2`, [page.limit, (page.page - 1) * page.limit]);
  return { data: result.rows, meta: { ...page, total: count.rows[0].total } };
}

export async function findCemetery(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT ${cemeteryColumns} FROM cemeteries c WHERE c.id=$1 AND c.is_active`, [id])).rows[0];
}

export async function listZones(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT id, name FROM zones WHERE cemetery_id=$1 AND is_active ORDER BY name, id`, [id])).rows;
}

export async function listBlocks(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT b.id, b.code, b.name, b.zone_id AS "zoneId"
    FROM blocks b JOIN zones z ON z.id=b.zone_id
    WHERE b.cemetery_id=$1 AND b.is_active AND z.is_active ORDER BY b.code, b.id`, [id])).rows;
}

export async function availability(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT b.id AS "blockId", b.code, b.name,
    count(p.id) FILTER (WHERE p.status='AVAILABLE')::integer AS available,
    count(p.id) FILTER (WHERE p.status='RESERVED')::integer AS reserved,
    count(p.id) FILTER (WHERE p.status='OCCUPIED')::integer AS occupied,
    count(p.id) FILTER (WHERE p.status='RESTRICTED')::integer AS restricted,
    count(p.id) FILTER (WHERE p.status='INACTIVE')::integer AS inactive
    FROM blocks b JOIN zones z ON z.id=b.zone_id LEFT JOIN plots p ON p.block_id=b.id
    WHERE b.cemetery_id=$1 AND b.is_active AND z.is_active
    GROUP BY b.id ORDER BY b.code, b.id`, [id])).rows;
}

export async function findBlock(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT b.id ${visibleBlock}`, [id])).rows[0];
}

export async function listPlots(pool: pg.Pool, id: string, page: Page) {
  const count = await pool.query('SELECT count(*)::integer AS total FROM plots WHERE block_id=$1', [id]);
  const result = await pool.query(`SELECT id, plot_number AS "plotNumber", status, version,
    ST_Y(location::geometry) AS latitude, ST_X(location::geometry) AS longitude
    FROM plots WHERE block_id=$1 ORDER BY plot_number, id LIMIT $2 OFFSET $3`,
  [id, page.limit, (page.page - 1) * page.limit]);
  return { data: result.rows, meta: { ...page, total: count.rows[0].total } };
}

function escapeLike(value: string) {
  return value.replace(/[\\%_]/g, '\\$&');
}

export async function searchGraves(pool: pg.Pool, search: Search) {
  const values = [`%${escapeLike(search.q)}%`, search.cemeteryId ?? null,
    search.blockId ?? null, search.plotNumber];
  const where = `WHERE ${visibleGrave} AND g.deceased_name ILIKE $1
    AND ($2::uuid IS NULL OR c.id=$2) AND ($3::uuid IS NULL OR b.id=$3)
    AND ($4='' OR lower(p.plot_number)=lower($4))`;
  const count = await pool.query(`SELECT count(*)::integer AS total ${graveFrom} ${where}`, values);
  const result = await pool.query(`SELECT ${graveColumns} ${graveFrom} ${where}
    ORDER BY CASE WHEN lower(btrim(g.deceased_name))=lower($5) THEN 0
      WHEN g.deceased_name ILIKE $6 THEN 1 ELSE 2 END,
      lower(g.deceased_name), g.id LIMIT $7 OFFSET $8`,
  [...values, search.q, `${escapeLike(search.q)}%`, search.limit, (search.page - 1) * search.limit]);
  return { data: result.rows, meta: { page: search.page, limit: search.limit, total: count.rows[0].total } };
}

export async function findGrave(pool: pg.Pool, id: string) {
  return (await pool.query(`SELECT ${graveColumns} ${graveFrom} WHERE ${visibleGrave} AND g.id=$1`, [id])).rows[0];
}
