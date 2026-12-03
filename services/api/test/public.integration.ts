import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import { test } from 'node:test';
import pg from 'pg';
import { createApp } from '../src/app.ts';
import { readConfig } from '../src/config.ts';
import { applyMigrations, seedDemo } from '../src/database.ts';

const cemeteryId = '10000000-0000-4000-8000-000000000001';
const blockId = '12000000-0000-4000-8000-000000000001';
const plotId = '13000000-0000-4000-8000-000000000004';
const graveId = '14000000-0000-4000-8000-000000000001';
const id = (n: number) => `90000000-0000-4000-8000-${String(n).padStart(12, '0')}`;

test('public flow on an isolated PostGIS database', { timeout: 120000 }, async t => {
  const config = readConfig();
  const admin = new pg.Client({ connectionString: config.databaseUrl, connectionTimeoutMillis: 5000 });
  const databaseName = `smart_cemetery_test_${randomBytes(6).toString('hex')}`;
  const databaseUrl = new URL(config.databaseUrl);
  databaseUrl.pathname = `/${databaseName}`;
  let created = false;
  let client: pg.Client | undefined;
  let pool: pg.Pool | undefined;
  let server: ReturnType<ReturnType<typeof createApp>['listen']> | undefined;
  try {
    await admin.connect();
    await admin.query(`CREATE DATABASE "${databaseName}"`);
    created = true;
    client = new pg.Client({ connectionString: databaseUrl.href });
    await client.connect();
    const db = client;

    await t.test('migration and seed are repeatable, guarded, and preserve edits', async () => {
      await applyMigrations(db);
      await applyMigrations(db);
      const checksum = (await db.query('SELECT checksum FROM schema_migrations ORDER BY name LIMIT 1')).rows[0].checksum;
      await db.query("UPDATE schema_migrations SET checksum='changed' WHERE name='001_extensions.sql'");
      await assert.rejects(applyMigrations(db), /Migration berubah/);
      await db.query("UPDATE schema_migrations SET checksum=$1 WHERE name='001_extensions.sql'", [checksum]);
      await seedDemo(db, 'development');
      await seedDemo(db, 'development');
      const counts = await db.query(`SELECT
        (SELECT count(*)::int FROM cemeteries) AS cemeteries,
        (SELECT count(*)::int FROM zones) AS zones,
        (SELECT count(*)::int FROM blocks) AS blocks,
        (SELECT count(*)::int FROM plots) AS plots,
        (SELECT count(*)::int FROM graves) AS graves,
        (SELECT count(*)::int FROM applications) AS applications,
        (SELECT count(*)::int FROM reservations) AS reservations,
        (SELECT count(*)::int FROM users WHERE auth_user_id IS NULL) AS profiles`);
      assert.deepEqual(counts.rows[0], { cemeteries: 1, zones: 2, blocks: 4, plots: 32,
        graves: 12, applications: 4, reservations: 2, profiles: 3 });
      assert.deepEqual((await db.query('SELECT status, count(*)::int AS count FROM plots GROUP BY status ORDER BY status')).rows,
        [{ status: 'AVAILABLE', count: 14 }, { status: 'RESERVED', count: 2 },
          { status: 'OCCUPIED', count: 12 }, { status: 'RESTRICTED', count: 2 }, { status: 'INACTIVE', count: 2 }]);
      assert.equal((await db.query(`SELECT p.id FROM plots p WHERE
        (p.status='OCCUPIED' AND NOT EXISTS (SELECT 1 FROM graves g WHERE g.plot_id=p.id AND g.is_active)) OR
        (p.status='RESERVED' AND NOT EXISTS (SELECT 1 FROM reservations r WHERE r.plot_id=p.id AND r.status='active'))`)).rowCount, 0);
      await db.query("UPDATE cemeteries SET name='Edited demo' WHERE id=$1", [cemeteryId]);
      await seedDemo(db, 'development');
      assert.equal((await db.query('SELECT name FROM cemeteries WHERE id=$1', [cemeteryId])).rows[0].name, 'Edited demo');
      await db.query("UPDATE cemeteries SET name='Demo Cemetery Campus' WHERE id=$1", [cemeteryId]);
      await assert.rejects(seedDemo(db, 'production'), /development/);
      await assert.rejects(seedDemo(db, undefined), /development/);
    });

    await t.test('database rejects duplicate active graves/reservations and broken hierarchy', async () => {
      await assert.rejects(db.query(`INSERT INTO graves(plot_id, deceased_name, burial_date)
        VALUES ('13000000-0000-4000-8000-000000000001', 'Duplicate', '2025-01-01')`), { code: '23505' });
      await assert.rejects(db.query(`INSERT INTO reservations(application_id, plot_id, block_id)
        VALUES ('15000000-0000-4000-8000-000000000003', $1, $2)`, [plotId, blockId]), { code: '23505' });
      await assert.rejects(db.query(`INSERT INTO reservations(application_id, plot_id, block_id)
        VALUES ('15000000-0000-4000-8000-000000000003', '13000000-0000-4000-8000-000000000013', $1)`, [blockId]), { code: '23503' });
      await assert.rejects(db.query(`UPDATE blocks SET cemetery_id=$1 WHERE id=$2`, [id(1), blockId]), { code: '23503' });
      await assert.rejects(db.query('UPDATE plots SET version=0 WHERE id=$1', [plotId]), { code: '23514' });
    });

    pool = new pg.Pool({ connectionString: databaseUrl.href, connectionTimeoutMillis: 1000, query_timeout: 3000 });
    server = createApp(async () => { await pool!.query('SELECT PostGIS_Version() FROM graves LIMIT 0'); }, pool).listen(0, '127.0.0.1');
    await once(server, 'listening');
    const address = server.address();
    assert.ok(address && typeof address !== 'string');
    const base = `http://127.0.0.1:${address.port}`;
    async function get(path: string, status = 200) {
      const response = await fetch(`${base}${path}`);
      assert.equal(response.status, status, path);
      assert.ok(response.headers.get('x-request-id'));
      return response.json();
    }

    await t.test('navigation graph is repeatable, scoped, active and constrained', async () => {
      const path = `/api/v1/cemeteries/${cemeteryId}/navigation-graph`;
      const graph = await get(path);
      assert.deepEqual(graph.meta, {});
      assert.equal(graph.data.nodes.length, 7);
      assert.equal(graph.data.edges.length, 6);
      assert.equal(graph.data.blockAccess.length, 4);
      assert.deepEqual(Object.keys(graph.data).sort(), ['blockAccess', 'cemeteryId', 'edges', 'nodes']);
      assert.deepEqual(Object.keys(graph.data.nodes[0]).sort(), ['id', 'kind', 'label', 'latitude', 'longitude']);
      assert.ok(graph.data.edges.every((e: any) => e.distanceMeters > 0));
      const entrance = '17000000-0000-4000-8000-000000000001';
      await assert.rejects(db.query('UPDATE navigation_edges SET distance_meters=0'), { code: '23514' });
      await assert.rejects(db.query("UPDATE navigation_edges SET distance_meters='NaN'"), { code: '23514' });
      await assert.rejects(db.query('UPDATE navigation_edges SET to_node_id=from_node_id'), { code: '23514' });
      await db.query(`INSERT INTO cemeteries(id,name,address,location)
        VALUES ($1,'Other graph','test',ST_SetSRID(ST_MakePoint(0,0),4326))`, [id(70)]);
      const other = await get(`/api/v1/cemeteries/${id(70)}/navigation-graph`);
      assert.deepEqual(other.data, { cemeteryId: id(70), nodes: [], edges: [], blockAccess: [] });
      await assert.rejects(db.query('UPDATE navigation_nodes SET cemetery_id=$1 WHERE id=$2', [id(70), entrance]), { code: '23503' });
      await db.query('UPDATE navigation_nodes SET is_active=false WHERE id=$1', [entrance]);
      const inactive = await get(path);
      assert.equal(inactive.data.nodes.length, 6);
      assert.equal(inactive.data.edges.length, 5);
      await db.query('UPDATE navigation_nodes SET is_active=true WHERE id=$1', [entrance]);
      await db.query('UPDATE blocks SET is_active=false WHERE id=$1', [blockId]);
      assert.equal((await get(path)).data.blockAccess.length, 3);
      await db.query('UPDATE blocks SET is_active=true WHERE id=$1', [blockId]);
      await db.query('UPDATE cemeteries SET is_active=false WHERE id=$1', [id(70)]);
      await get(`/api/v1/cemeteries/${id(70)}/navigation-graph`, 404);
      await db.query('DELETE FROM cemeteries WHERE id=$1', [id(70)]);
      await get('/api/v1/cemeteries/invalid/navigation-graph', 400);
      await get(`${path}?page=1`, 400);
      await get(`/api/v1/cemeteries/${id(71)}/navigation-graph`, 404);
    });

    await t.test('real readiness, cemetery detail, counts and paginated plots', async () => {
      assert.deepEqual(await get('/ready'), { status: 'ready' });
      const list = await get('/api/v1/cemeteries');
      assert.deepEqual(list.meta, { page: 1, limit: 20, total: 1 });
      assert.deepEqual(Object.keys(list.data[0]).sort(), ['address', 'id', 'latitude', 'longitude', 'name']);
      const detail = await get(`/api/v1/cemeteries/${cemeteryId}`);
      assert.equal(detail.data.zones.length, 2);
      assert.equal(detail.data.zones.flatMap((zone: any) => zone.blocks).length, 4);
      const availability = await get(`/api/v1/cemeteries/${cemeteryId}/availability`);
      const totals = availability.data.blocks.reduce((sum: any, block: any) => {
        for (const key of Object.keys(sum)) sum[key] += block[key];
        return sum;
      }, { available: 0, reserved: 0, occupied: 0, restricted: 0, inactive: 0 });
      assert.deepEqual(totals, { available: 14, reserved: 2, occupied: 12, restricted: 2, inactive: 2 });
      assert.equal(availability.data.blocks[2].reserved, 0);
      const plots = await get(`/api/v1/blocks/${blockId}/plots?limit=2&page=2`);
      assert.deepEqual(plots.meta, { page: 2, limit: 2, total: 8 });
      assert.equal(plots.data[0].plotNumber, 'A1-03');
      assert.equal(plots.data[1].status, 'RESERVED');
      const empty = await get(`/api/v1/blocks/${blockId}/plots?page=100`);
      assert.equal(empty.data.length, 0);
      assert.equal(empty.meta.total, 8);
    });

    await t.test('search, filter, public detail and privacy whitelist', async () => {
      const search = await get('/api/v1/search/graves?q=Siti');
      assert.equal(search.meta.total, 2);
      assert.equal((await get(`/api/v1/search/graves?q=Siti&cemeteryId=${cemeteryId}&blockId=${blockId}&plotNumber=A1-01`)).meta.total, 1);
      assert.equal((await get('/api/v1/search/graves?q=missing')).meta.total, 0);
      assert.equal((await get('/api/v1/search/graves')).meta.total, 12);
      const detail = (await get(`/api/v1/graves/${graveId}`)).data;
      assert.deepEqual(Object.keys(detail).sort(), ['block', 'burialDate', 'cemetery', 'deceasedName', 'id', 'plot', 'zone']);
      assert.deepEqual(Object.keys(detail.plot).sort(), ['id', 'latitude', 'longitude', 'plotNumber']);
      assert.equal(detail.burialDate, '2025-01-02');
      for (const forbidden of ['nik', 'phone', 'applicant', 'document', 'authUserId', 'publicNote']) {
        assert.ok(!JSON.stringify(search).includes(forbidden));
      }
      const page = await get('/api/v1/search/graves?limit=1&page=2');
      assert.equal(page.data.length, 1);
      assert.equal(page.meta.total, 12);
    });

    await t.test('ranking, literal wildcards, and cross-cemetery isolation', async () => {
      await db.query(`INSERT INTO cemeteries(id,name,address,location) VALUES ($1,'Second','Synthetic',ST_GeogFromText('SRID=4326;POINT(106.81 -6.21)'))`, [id(1)]);
      await db.query('INSERT INTO zones(id,cemetery_id,name) VALUES ($1,$2,$3)', [id(2), id(1), 'Second Zone']);
      await db.query('INSERT INTO blocks(id,zone_id,cemetery_id,code,name) VALUES ($1,$2,$3,$4,$5)', [id(3), id(2), id(1), 'C1', 'Second Block']);
      const names = ['Siti', 'Siti Zeta', 'Bu Siti', 'Literal 100% Demo', 'Literal_under Demo', 'Literal\\ Demo', 'Private sentinel'];
      for (let n = 0; n < names.length; n++) {
        await db.query(`INSERT INTO plots(id,block_id,plot_number,location,status)
          VALUES ($1,$2,$3,ST_GeogFromText('SRID=4326;POINT(106.81 -6.21)'),'OCCUPIED')`, [id(10 + n), id(3), `C1-${n}`]);
        await db.query(`INSERT INTO graves(id,plot_id,deceased_name,burial_date,visibility)
          VALUES ($1,$2,$3,'2025-01-01',$4)`, [id(30 + n), id(10 + n), names[n], n === 6 ? 'PRIVATE' : 'PUBLIC']);
      }
      await db.query(`INSERT INTO graves(id,plot_id,deceased_name,burial_date,is_active)
        VALUES ($1,$2,'Inactive sentinel','2024-01-01',false)`, [id(50), id(10)]);
      const ranked = await get('/api/v1/search/graves?q=siti');
      assert.deepEqual(ranked.data.map((grave: any) => grave.deceasedName), ['Siti', 'Siti Contoh', 'Siti Demo', 'Siti Zeta', 'Bu Siti']);
      assert.equal((await get(`/api/v1/search/graves?q=siti&cemeteryId=${cemeteryId}`)).meta.total, 2);
      assert.equal((await get(`/api/v1/search/graves?q=siti&blockId=${id(3)}`)).meta.total, 3);
      assert.equal((await get(`/api/v1/search/graves?cemeteryId=${cemeteryId}&blockId=${id(3)}`)).meta.total, 0);
      for (const value of ['%', '_', '\\']) {
        assert.equal((await get(`/api/v1/search/graves?q=${encodeURIComponent(value)}`)).meta.total, 1);
      }
      assert.equal((await get(`/api/v1/search/graves?q=${encodeURIComponent("' OR 1=1 --")}`)).meta.total, 0);
      await get(`/api/v1/graves/${id(36)}`, 404);
      await get(`/api/v1/graves/${id(50)}`, 404);
      assert.equal((await get('/api/v1/search/graves?q=sentinel')).meta.total, 0);
      for (const [table, entityId] of [['cemeteries', id(1)], ['zones', id(2)], ['blocks', id(3)]]) {
        await db.query(`UPDATE ${table} SET is_active=false WHERE id=$1`, [entityId]);
        await get(`/api/v1/graves/${id(30)}`, 404);
        await get(`/api/v1/blocks/${id(3)}/plots`, 404);
        assert.equal((await get(`/api/v1/search/graves?cemeteryId=${id(1)}`)).meta.total, 0);
        if (table === 'cemeteries') {
          await get(`/api/v1/cemeteries/${id(1)}`, 404);
          await get(`/api/v1/cemeteries/${id(1)}/availability`, 404);
        }
        await db.query(`UPDATE ${table} SET is_active=true WHERE id=$1`, [entityId]);
      }
      await assert.rejects(db.query('UPDATE applications SET cemetery_id=$1 WHERE id=$2', [id(1), '15000000-0000-4000-8000-000000000003']), { code: '23503' });
    });

    await t.test('invalid input and missing entities use consistent errors', async () => {
      for (const suffix of ['?page=0', '?limit=101', '?page=1.5', '?page=abc', '?limit=0', '?page=1&page=2',
        '?q=a&q=b', '?q[]=a', '?cemeteryId=invalid', '?blockId=invalid', '?q=' + 'a'.repeat(101),
        '?plotNumber=' + 'a'.repeat(51), '?q=%00', '?plotNumber=%00', '?page=999999999999999999999', '?unknown=1']) {
        const result = await get(`/api/v1/search/graves${suffix}`, 400);
        assert.equal(result.error.code, 'VALIDATION_ERROR');
      }
      for (const path of ['/cemeteries/bad', '/blocks/bad/plots', '/graves/bad', '/graves/%ZZ']) {
        await get(`/api/v1${path}`, 400);
      }
      await get(`/api/v1/graves/${id(99)}`, 404);
      await get(`/api/v1/cemeteries/${id(99)}`, 404);
      await get(`/api/v1/blocks/${id(99)}/plots`, 404);
      await get(`/api/v1/cemeteries/${cemeteryId}?extra=1`, 400);
    });

    await t.test('database outage returns sanitized 503', async () => {
      const deadUrl = new URL(databaseUrl);
      deadUrl.port = '1';
      const deadPool = new pg.Pool({ connectionString: deadUrl.href, connectionTimeoutMillis: 1000 });
      const deadServer = createApp(async () => { await deadPool.query('SELECT 1'); }, deadPool).listen(0, '127.0.0.1');
      try {
        await once(deadServer, 'listening');
        const deadAddress = deadServer.address();
        assert.ok(deadAddress && typeof deadAddress !== 'string');
        const response = await fetch(`http://127.0.0.1:${deadAddress.port}/api/v1/cemeteries`);
        assert.equal(response.status, 503);
        assert.deepEqual(await response.json(), { error: { code: 'TEMPORARILY_UNAVAILABLE',
          message: 'Database belum siap. Silakan coba lagi.', details: {} } });
      } finally {
        await new Promise<void>(resolve => deadServer.close(() => resolve()));
        await deadPool.end();
      }
    });
  } finally {
    if (server) await new Promise<void>(resolve => server!.close(() => resolve()));
    await pool?.end();
    await client?.end();
    if (created) await admin.query(`DROP DATABASE "${databaseName}" WITH (FORCE)`);
    await admin.end();
  }
});
