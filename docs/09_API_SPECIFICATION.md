# REST API Specification

## Base URL

```text
/api/v1
```

## Implementasi tahap 1

Tujuh endpoint publik tersedia: cemetery list/detail/availability/navigation-graph,
block plots, search graves, dan grave detail. `GET /me` sudah ditambahkan pada kode
tahap B, tetapi verifikasi terhadap Supabase nyata masih terhambat lingkungan lokal.
Endpoint application/officer/admin di bawah masih kontrak tahap berikutnya.
`/health` dan `/ready` berada di root.

### GET /me — tahap B

Header `Authorization: Bearer <access_token>` wajib. JWT HS256 lokal harus memiliki
signature valid, issuer yang dikonfigurasi, audience `authenticated`, expiry,
`sub` UUID, email, dan claim `role: authenticated`. Role domain selalu dari tabel
users; user_metadata tidak memberi hak. Profile baru dibuat dengan role user;
profile fixture dengan auth_user_id kosong tidak dihubungkan berdasarkan email.

Success: `{data: {id,authUserId,email,fullName,role,assignments:[{cemeteryId,name}]},meta:{}}`.
Field privat ini hanya tersedia setelah login; tidak ditambahkan pada endpoint publik.
401 untuk token hilang/invalid/expired; 403 untuk profile nonaktif atau email profile
yang sudah dipakai identitas lain; 503 bila Auth belum dikonfigurasi/database tidak tersedia.
Register/login/refresh/logout langsung melalui Supabase Auth lokal, bukan endpoint domain.
Panduan: [Auth lokal](LOCAL_AUTH.md). `/auth/verified` hanya halaman konfirmasi teks.

Snapshot navigasi mobile format v2 menggabungkan graph, detail TPU, semua halaman
`GET /blocks/:id/plots`, dan waktu snapshot. Tujuh endpoint publik tetap kompatibel;
tidak ada endpoint peta baru. Cache v1 tetap dapat dibaca tanpa pengayaan petak.

Semua success publik memakai `{data,meta}`. Daftar mengembalikan `data` array dan
`meta: {page,limit,total}`; default 1/20, maksimum limit 100. Detail memakai `meta: {}`.
Nomor halaman harus integer positif dan offset berada dalam rentang safe integer.

Cemetery list berisi `id,name,address,latitude,longitude`; detail menambahkan
`zones: [{id,name,blocks:[{id,code,name}]}]`. Hanya hierarchy aktif yang ditampilkan.
Availability memakai bentuk contoh di bawah, ditambah `code,name` per blok;
kelima jumlah status selalu ada, termasuk nol. Petak berisi
`id,plotNumber,status,version,latitude,longitude` dan memakai pagination.

Hasil pencarian dan detail grave memiliki bentuk sama:

```json
{
  "id": "uuid",
  "deceasedName": "Siti Demo",
  "burialDate": "2025-01-02",
  "cemetery": {"id": "uuid", "name": "Demo Cemetery Campus"},
  "zone": {"id": "uuid", "name": "Zone A"},
  "block": {"id": "uuid", "code": "A1", "name": "Blok A1"},
  "plot": {"id": "uuid", "plotNumber": "A1-01", "latitude": -6.2, "longitude": 106.8}
}
```

Nama dicari case-insensitive secara parsial; ranking exact setelah trim/case
normalization, prefix, lalu partial; tie-break nama dan ID. `%`, `_`, dan backslash
adalah karakter literal. `plotNumber` adalah exact match case-insensitive.
Filter yang diberikan digabung AND; nama kosong menampilkan semua grave publik aktif.
`q` maksimum 100 karakter, `plotNumber` maksimum 50; control character ditolak.
Filter UUID kosong dianggap tidak diberikan. Query berulang/tidak dikenal, UUID
invalid, atau pagination invalid menghasilkan 400 `VALIDATION_ERROR`.
Detail tanpa query; parameter tambahan ditolak. Data tersembunyi/tidak ada 404;
dependency database tidak tersedia 503. Semua respons memiliki `X-Request-ID`.

NIK, telepon, alamat pemohon, profile, attachment, dan `publicNote` tidak ikut
response publik. Alamat cemetery pada cemetery detail/list adalah informasi TPU.

## Authentication

Protected endpoint:

```http
Authorization: Bearer <JWT>
```

## Standard Success Response

```json
{
  "data": {},
  "meta": {}
}
```

## Standard Error Response

```json
{
  "error": {
    "code": "PLOT_NOT_AVAILABLE",
    "message": "Tidak ada petak tersedia pada blok yang dipilih.",
    "details": {}
  }
}
```

## Public Endpoints

### GET /cemeteries

List cemetery aktif.

### GET /cemeteries/:id

Detail cemetery.

### GET /cemeteries/:id/availability

Response contoh:

```json
{
  "data": {
    "cemeteryId": "uuid",
    "blocks": [
      {
        "blockId": "uuid",
        "available": 4,
        "reserved": 2,
        "occupied": 18,
        "restricted": 1,
        "inactive": 0
      }
    ]
  }
}
```

### GET /search/graves

Query:

```text
?q=siti&cemeteryId=&blockId=&plotNumber=
```

### GET /graves/:id

Hanya public-safe fields.

### GET /blocks/:id/plots

Mengembalikan status petak untuk visualisasi.

### GET /cemeteries/:id/navigation-graph

Graph aktif milik satu TPU; tanpa pagination dan tanpa query parameter.
Cemetery tersembunyi/tidak ada menghasilkan 404, UUID/query invalid 400,
database tidak tersedia 503. TPU tanpa graph mengembalikan array kosong.

```json
{
  "data": {
    "cemeteryId": "uuid",
    "nodes": [{"id":"uuid","label":"Pintu masuk demo","kind":"ENTRANCE","latitude":-6.2003,"longitude":106.7999}],
    "edges": [{"id":"uuid","fromNodeId":"uuid-a","toNodeId":"uuid-b","distanceMeters":22.1}],
    "blockAccess": [{"blockId":"uuid","nodeId":"uuid"}]
  },
  "meta": {}
}
```

Node kind: `ENTRANCE`, `INTERSECTION`, `BLOCK_ACCESS`. Setiap edge dua arah;
jarak meter positif dan finite. Hanya edge dengan kedua node aktif ditampilkan.
Akses blok hanya untuk hierarchy aktif. Composite FK menolak relasi lintas TPU;
ID node asal lebih kecil dari tujuan agar edge terbalik tidak terduplikasi.
Urutan node/edge berdasarkan ID, akses berdasarkan blockId.
Graph demo sintetis memiliki 7 node, 6 edge, dan 4 akses blok. Ini bukan jalur
hasil survei dan tidak boleh dipakai sebagai arahan perjalanan lapangan.
Mobile menghitung Dijkstra dari titik awal manual dan memisahkan jarak rute dari
jarak garis lurus Haversine. Graph dan detail TPU dicache bersama pada storage
privat Android, dipisahkan per base URL/TPU. Snapshot terakhir hanya dipakai ketika
koneksi gagal atau server 503, dengan label offline dan waktu pembaruan; bukan
status petak terbaru. Respons 404/invalid tidak diganti cache.

## User Endpoints

### POST /applications/drafts

Membuat draft.

### PATCH /applications/:id/draft

Mengubah draft milik user.

### POST /applications/:id/submit

Server:

1. lock kandidat plot;
2. pilih satu plot available;
3. validasi ulang;
4. ubah plot ke reserved;
5. buat reservation;
6. ubah application ke submitted;
7. commit.

Response:

```json
{
  "data": {
    "applicationId": "uuid",
    "status": "SUBMITTED",
    "reservation": {
      "plotId": "uuid",
      "plotNumber": "B-12"
    }
  }
}
```

### GET /applications

Hanya application milik user.

### GET /applications/:id

Ownership check wajib.

## Officer Endpoints

### POST /sync/operations

Request:

```json
{
  "operationId": "uuid",
  "entityType": "plot",
  "entityId": "uuid",
  "baseVersion": 7,
  "action": "UPDATE_PLOT",
  "payload": {
    "status": "OCCUPIED"
  }
}
```

Success:

```json
{
  "data": {
    "operationId": "uuid",
    "entityId": "uuid",
    "newVersion": 8,
    "syncStatus": "SYNCED"
  }
}
```

Conflict:

```http
409 Conflict
```

```json
{
  "error": {
    "code": "VERSION_CONFLICT",
    "message": "Data pada server telah berubah.",
    "details": {
      "serverVersion": 8
    }
  }
}
```

### POST /uploads/presign

Jika storage memakai signed upload URL.

### GET /officer/cemeteries/:id/snapshot

Snapshot data untuk cache.

## Admin Endpoints

Custom dashboard belum dibuat, tetapi endpoint berikut boleh tersedia:

- `PATCH /admin/applications/:id/status`
- `POST /admin/officers`
- `POST /admin/cemeteries`
- `POST /admin/seed/reset` hanya development

Endpoint development tidak boleh aktif pada production.

## Pagination

Gunakan cursor atau offset. Untuk MVP:

```text
?page=1&limit=20
```

Maksimum default disarankan 100.
