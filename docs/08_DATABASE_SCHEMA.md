# Database Schema

Dokumen ini adalah rancangan logical schema. Implementasi final dibuat melalui migration.

## Extension

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS citext;
```

## Core Tables

### users

```text
id uuid PK
auth_user_id uuid UNIQUE
email citext UNIQUE
full_name text
role enum(user, officer, admin)
is_active boolean
created_at timestamptz
updated_at timestamptz
```

### officer_assignments

```text
id uuid PK
user_id uuid FK users
cemetery_id uuid FK cemeteries
created_at timestamptz
UNIQUE(user_id, cemetery_id)
```

### cemeteries

```text
id uuid PK
name text
address text
location geography(Point,4326)
area_geometry geometry(Polygon,4326) nullable
service_hours jsonb
is_active boolean
created_at timestamptz
updated_at timestamptz
```

### zones

```text
id uuid PK
cemetery_id uuid FK
name text
geometry geometry(Polygon,4326)
created_at timestamptz
updated_at timestamptz
```

### blocks

```text
id uuid PK
zone_id uuid FK
code text
name text
geometry geometry(Polygon,4326)
is_active boolean
created_at timestamptz
updated_at timestamptz
UNIQUE(zone_id, code)
```

### plots

```text
id uuid PK
block_id uuid FK
plot_number text
location geography(Point,4326)
status plot_status
version integer NOT NULL DEFAULT 1
last_updated_by uuid FK users nullable
created_at timestamptz
updated_at timestamptz
UNIQUE(block_id, plot_number)
```

### graves

```text
id uuid PK
plot_id uuid FK plots
deceased_name text
burial_date date
public_note text nullable
visibility grave_visibility
is_active boolean
created_at timestamptz
updated_at timestamptz
```

Gunakan partial unique index agar satu plot hanya memiliki satu grave aktif:

```sql
CREATE UNIQUE INDEX uq_active_grave_per_plot
ON graves(plot_id)
WHERE is_active = true;
```

### applications

```text
id uuid PK
applicant_user_id uuid FK users
cemetery_id uuid FK cemeteries
block_id uuid FK blocks
status application_status
applicant_name text
nik text
phone text
address text
submitted_at timestamptz nullable
reviewed_by uuid FK users nullable
reviewed_at timestamptz nullable
review_note text nullable
created_at timestamptz
updated_at timestamptz
```

### reservations

```text
id uuid PK
application_id uuid FK applications UNIQUE
plot_id uuid FK plots
status enum(active, released, completed)
created_at timestamptz
released_at timestamptz nullable
completed_at timestamptz nullable
```

```sql
CREATE UNIQUE INDEX uq_active_reservation_per_plot
ON reservations(plot_id)
WHERE status = 'active';
```

### attachments

```text
id uuid PK
owner_type text
owner_id uuid
category text
storage_bucket text
object_key text
mime_type text
size_bytes bigint
checksum text nullable
created_by uuid FK users
created_at timestamptz
```

### sync_operations

```text
operation_id uuid PK
actor_user_id uuid FK users
entity_type text
entity_id uuid
request_hash text
result_status text
result_payload jsonb nullable
processed_at timestamptz
```

### audit_logs

```text
id uuid PK
actor_user_id uuid nullable
action text
entity_type text
entity_id uuid
before_data jsonb nullable
after_data jsonb nullable
metadata jsonb nullable
created_at timestamptz
```

### navigation_nodes

```text
id uuid PK
cemetery_id uuid FK
code text
location geography(Point,4326)
node_type text
```

### navigation_edges

```text
id uuid PK
cemetery_id uuid FK
from_node_id uuid FK navigation_nodes
to_node_id uuid FK navigation_nodes
distance_meters numeric
is_bidirectional boolean
is_active boolean
```

## Recommended Indexes

```sql
CREATE INDEX idx_graves_name_trgm
ON graves USING gin (deceased_name gin_trgm_ops);

CREATE INDEX idx_plots_block_status
ON plots(block_id, status);

CREATE INDEX idx_applications_user
ON applications(applicant_user_id, created_at DESC);

CREATE INDEX idx_plots_location
ON plots USING gist(location);

CREATE INDEX idx_cemeteries_location
ON cemeteries USING gist(location);
```

## Timestamp Policy

Database menyimpan `timestamptz` dalam UTC. Mobile mengubah ke zona waktu lokal untuk tampilan.
