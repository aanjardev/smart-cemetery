# REST API Specification

## Base URL

```text
/api/v1
```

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

Graph untuk cache mobile.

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
