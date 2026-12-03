CREATE TABLE navigation_nodes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cemetery_id uuid NOT NULL REFERENCES cemeteries(id),
  label text NOT NULL CHECK (btrim(label) <> ''),
  kind text NOT NULL CHECK (kind IN ('ENTRANCE', 'INTERSECTION', 'BLOCK_ACCESS')),
  location geography(Point,4326) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (id, cemetery_id)
);
CREATE TABLE navigation_edges (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cemetery_id uuid NOT NULL REFERENCES cemeteries(id),
  from_node_id uuid NOT NULL,
  to_node_id uuid NOT NULL,
  distance_meters double precision NOT NULL CHECK (distance_meters > 0 AND distance_meters < 'Infinity'::float8),
  is_active boolean NOT NULL DEFAULT true,
  FOREIGN KEY (from_node_id, cemetery_id) REFERENCES navigation_nodes(id, cemetery_id),
  FOREIGN KEY (to_node_id, cemetery_id) REFERENCES navigation_nodes(id, cemetery_id),
  CHECK (from_node_id < to_node_id),
  UNIQUE (from_node_id, to_node_id)
);
-- Each edge is walkable in both directions; canonical UUID order prevents duplicates.
CREATE TABLE block_navigation_access (
  block_id uuid PRIMARY KEY,
  cemetery_id uuid NOT NULL,
  node_id uuid NOT NULL,
  FOREIGN KEY (block_id, cemetery_id) REFERENCES blocks(id, cemetery_id),
  FOREIGN KEY (node_id, cemetery_id) REFERENCES navigation_nodes(id, cemetery_id)
);
CREATE INDEX idx_navigation_nodes_location ON navigation_nodes USING gist(location);
CREATE INDEX idx_navigation_nodes_cemetery ON navigation_nodes(cemetery_id);
CREATE INDEX idx_navigation_edges_cemetery ON navigation_edges(cemetery_id);
