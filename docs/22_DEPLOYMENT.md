# Deployment

## Environments

```text
development
staging
production
```

Untuk tugas, minimum:

- local development;
- satu staging/demo environment.

## Recommended MVP Hosting

### Database/Auth/Storage

Supabase project.

Gunakan:

- PostgreSQL;
- PostGIS;
- Auth;
- Storage.

### Backend

Pilihan:

- Render;
- Railway;
- Fly.io;
- cloud provider lain yang mendukung Node.js.

Backend harus dapat diakses Android device melalui HTTPS.

## Environment Variables

Backend contoh:

```text
NODE_ENV=
PORT=
DATABASE_URL=
SUPABASE_URL=
SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=
JWT_ISSUER=
JWT_AUDIENCE=
GOOGLE_MAPS_API_KEY=
```

Mobile:

```text
API_BASE_URL=
SUPABASE_URL=
SUPABASE_ANON_KEY=
GOOGLE_MAPS_API_KEY=
```

Jangan masukkan service role key ke mobile.

## Migration

Deployment order:

1. backup jika diperlukan;
2. run migration;
3. deploy backend;
4. health check;
5. deploy/update mobile build.

## Health Endpoint

```http
GET /health
```

Response:

```json
{
  "status": "ok"
}
```

Optional:

```http
GET /ready
```

untuk dependency readiness.

## Demo Reliability

Sebelum presentasi:

- seed data tersedia;
- backend sudah warm;
- device sudah login officer;
- graph sudah dicache;
- siapkan hotspot alternatif;
- tetap demo offline flow jika jaringan benar-benar gagal.
