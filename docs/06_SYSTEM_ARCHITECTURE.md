# System Architecture

## High-Level Architecture

```mermaid
flowchart LR
    M[Flutter Android App]
    N[4G / 5G / Wi-Fi]
    API[Node.js + Express API]
    DB[(PostgreSQL + PostGIS)]
    ST[(Object Storage)]
    AUTH[Supabase Auth / JWT]
    MAP[Google Maps SDK]
    FCM[FCM - optional MVP]
    SQL[(SQLite Local Cache + Sync Queue)]

    M <--> SQL
    M <--> N
    N <--> API
    API <--> DB
    API <--> ST
    AUTH --> M
    API --> AUTH
    M --> MAP
    API --> FCM
```

## Component Responsibilities

### Flutter Android App

- UI;
- location provider;
- camera;
- local validation;
- SQLite cache;
- offline operation queue;
- local Dijkstra;
- photo resize/compression;
- external Google Maps intent.

### Wireless Network

Transport aktual dapat berupa:

- 4G sebagai koneksi lapangan utama;
- Wi-Fi sebagai pendukung;
- 5G ketika tersedia.

Aplikasi tidak membuat business rule berbeda berdasarkan jenis jaringan, kecuali kebijakan upload besar.

### Node.js + Express

Backend adalah enforcement point untuk:

- authentication verification;
- RBAC;
- search orchestration;
- reservation;
- application workflow;
- optimistic concurrency;
- idempotency;
- audit log;
- signed file access.

### PostgreSQL + PostGIS

Source of truth untuk:

- struktur cemetery;
- spatial geometry;
- plot status;
- grave;
- application;
- reservation;
- version;
- operation log;
- audit log.

### Object Storage

Menyimpan:

- officer evidence photo;
- KTP/dokumen pengajuan;
- attachment lain.

### SQLite

Bukan source of truth. Hanya untuk:

- cache;
- navigation graph;
- pending operation;
- pending file metadata;
- local draft.

## Admin MVP Boundary

Custom admin dashboard belum dibuat.

Untuk development/MVP:

- seed script mengisi master data;
- endpoint admin dapat diuji dengan Postman/Bruno;
- dashboard Supabase dapat dipakai untuk inspection;
- business operation penting tetap melalui backend API.

## Deployment Boundary

Backend dan database boleh berada pada provider berbeda, tetapi aplikasi mobile hanya berkomunikasi dengan backend untuk domain operation.
