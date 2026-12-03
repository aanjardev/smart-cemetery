CREATE TYPE user_role AS ENUM ('user', 'officer', 'admin');
CREATE TYPE plot_status AS ENUM ('AVAILABLE', 'RESERVED', 'OCCUPIED', 'RESTRICTED', 'INACTIVE');
CREATE TYPE grave_visibility AS ENUM ('PUBLIC', 'PRIVATE');
CREATE TYPE application_status AS ENUM ('DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'NEED_REVISION', 'APPROVED', 'REJECTED');
CREATE TYPE reservation_status AS ENUM ('active', 'released', 'completed');

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_user_id uuid UNIQUE,
  email citext NOT NULL UNIQUE,
  full_name text NOT NULL CHECK (btrim(full_name) <> ''),
  role user_role NOT NULL DEFAULT 'user',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE cemeteries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (btrim(name) <> ''),
  address text NOT NULL,
  location geography(Point,4326) NOT NULL,
  area_geometry geometry(Polygon,4326),
  service_hours jsonb NOT NULL DEFAULT '{}',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE zones (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cemetery_id uuid NOT NULL REFERENCES cemeteries(id),
  name text NOT NULL CHECK (btrim(name) <> ''),
  geometry geometry(Polygon,4326),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, cemetery_id)
);
CREATE TABLE blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  zone_id uuid NOT NULL,
  cemetery_id uuid NOT NULL,
  code text NOT NULL CHECK (btrim(code) <> ''),
  name text NOT NULL,
  geometry geometry(Polygon,4326),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (zone_id, cemetery_id) REFERENCES zones(id, cemetery_id),
  UNIQUE (zone_id, code),
  UNIQUE (id, cemetery_id)
);
CREATE TABLE plots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  block_id uuid NOT NULL REFERENCES blocks(id),
  plot_number text NOT NULL CHECK (btrim(plot_number) <> ''),
  location geography(Point,4326) NOT NULL,
  status plot_status NOT NULL DEFAULT 'AVAILABLE',
  version integer NOT NULL DEFAULT 1 CHECK (version >= 1),
  last_updated_by uuid REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (block_id, plot_number),
  UNIQUE (id, block_id)
);
CREATE TABLE graves (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  plot_id uuid NOT NULL REFERENCES plots(id),
  deceased_name text NOT NULL CHECK (btrim(deceased_name) <> ''),
  burial_date date NOT NULL,
  public_note text,
  visibility grave_visibility NOT NULL DEFAULT 'PUBLIC',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE applications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  applicant_user_id uuid NOT NULL REFERENCES users(id),
  cemetery_id uuid NOT NULL,
  block_id uuid NOT NULL,
  status application_status NOT NULL DEFAULT 'DRAFT',
  applicant_name text NOT NULL,
  nik text NOT NULL CHECK (nik ~ '^[0-9]{16}$'),
  phone text NOT NULL,
  address text NOT NULL,
  submitted_at timestamptz,
  reviewed_by uuid REFERENCES users(id),
  reviewed_at timestamptz,
  review_note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (block_id, cemetery_id) REFERENCES blocks(id, cemetery_id),
  UNIQUE (id, block_id)
);
CREATE TABLE reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  application_id uuid NOT NULL UNIQUE,
  plot_id uuid NOT NULL,
  block_id uuid NOT NULL,
  status reservation_status NOT NULL DEFAULT 'active',
  created_at timestamptz NOT NULL DEFAULT now(),
  released_at timestamptz,
  completed_at timestamptz,
  FOREIGN KEY (application_id, block_id) REFERENCES applications(id, block_id),
  FOREIGN KEY (plot_id, block_id) REFERENCES plots(id, block_id)
);

CREATE UNIQUE INDEX uq_active_grave_per_plot ON graves(plot_id) WHERE is_active;
CREATE UNIQUE INDEX uq_active_reservation_per_plot ON reservations(plot_id) WHERE status = 'active';
CREATE INDEX idx_graves_name_trgm ON graves USING gin (deceased_name gin_trgm_ops);
CREATE INDEX idx_plots_block_status ON plots(block_id, status);
CREATE INDEX idx_applications_user ON applications(applicant_user_id, created_at DESC);
CREATE INDEX idx_plots_location ON plots USING gist(location);
CREATE INDEX idx_cemeteries_location ON cemeteries USING gist(location);
CREATE INDEX idx_zones_cemetery ON zones(cemetery_id);
CREATE INDEX idx_blocks_cemetery ON blocks(cemetery_id);
