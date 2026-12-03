-- Synthetic demonstration paths only. Not a surveyed or safe real-world route.
INSERT INTO navigation_nodes(id, cemetery_id, label, kind, location)
SELECT ('17000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid,
  '10000000-0000-4000-8000-000000000001', label, kind,
  ST_SetSRID(ST_MakePoint(longitude,latitude),4326)::geography
FROM (VALUES
  (1,'Pintu masuk demo','ENTRANCE',-6.2003,106.7999),
  (2,'Simpang demo A','INTERSECTION',-6.2001,106.7999),
  (3,'Simpang demo B','INTERSECTION',-6.1999,106.7999),
  (4,'Akses Blok A1','BLOCK_ACCESS',-6.2000,106.8000),
  (5,'Akses Blok A2','BLOCK_ACCESS',-6.1998,106.8000),
  (6,'Akses Blok B1','BLOCK_ACCESS',-6.1996,106.8000),
  (7,'Akses Blok B2','BLOCK_ACCESS',-6.1994,106.8000)
) AS fixture(n,label,kind,latitude,longitude)
ON CONFLICT DO NOTHING;

INSERT INTO navigation_edges(id,cemetery_id,from_node_id,to_node_id,distance_meters)
SELECT ('18000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid,
  a.cemetery_id,a.id,b.id,ST_Distance(a.location,b.location)
FROM (VALUES (1,1,2),(2,2,3),(3,2,4),(4,3,5),(5,3,6),(6,6,7)) AS fixture(n,a,b)
JOIN navigation_nodes a ON a.id=('17000000-0000-4000-8000-' || lpad(fixture.a::text,12,'0'))::uuid
JOIN navigation_nodes b ON b.id=('17000000-0000-4000-8000-' || lpad(fixture.b::text,12,'0'))::uuid
ON CONFLICT DO NOTHING;

INSERT INTO block_navigation_access(block_id,cemetery_id,node_id)
SELECT ('12000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid,
  '10000000-0000-4000-8000-000000000001',
  ('17000000-0000-4000-8000-' || lpad((n+3)::text,12,'0'))::uuid
FROM generate_series(1,4) n
ON CONFLICT DO NOTHING;
