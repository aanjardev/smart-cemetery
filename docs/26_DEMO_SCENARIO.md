# Demo Scenario

## Tujuan

Mendemonstrasikan mobile + wireless + backend + database + offline-first tanpa memakai data makam nyata.

## Preparation

- Android device;
- demo account user;
- demo account officer;
- demo site kampus;
- seed database sudah reset;
- satu plot available untuk reservation scenario;
- satu plot cached untuk offline update.

## Scenario 1 — Public Search

1. buka aplikasi;
2. tanpa login, cari `Siti`;
3. tampilkan hasil partial search;
4. buka grave detail;
5. tunjukkan cemetery, block, plot;
6. buka lokasi pada map.

**Point yang dijelaskan:** REST API, PostgreSQL search, public data.

## Scenario 2 — External + Internal Navigation

1. tekan `Buka di Google Maps`;
2. jelaskan ini adalah navigasi eksternal;
3. kembali ke app;
4. pilih internal navigation;
5. tampilkan rute hasil Dijkstra.

**Point:** GPS/Haversine vs Dijkstra.

## Scenario 3 — Application

1. login sebagai user;
2. pilih cemetery;
3. pilih block;
4. isi form dummy;
5. submit;
6. tampilkan plot yang dialokasikan server;
7. tampilkan status `SUBMITTED`;
8. tunjukkan plot berubah menjadi `RESERVED`.

**Point:** user tidak memilih petak; server memilih secara transactional.

## Scenario 4 — Officer Offline

1. login officer;
2. buka plot;
3. aktifkan airplane mode;
4. ubah data + foto dummy;
5. simpan;
6. tampilkan `Pending Sync`;
7. matikan airplane mode;
8. tunggu sync;
9. tampilkan `Synced`.

**Point:** SQLite queue + retry.

## Scenario 5 — Conflict Optional

1. mobile menyimpan base version lama;
2. data server diubah terlebih dahulu;
3. mobile sync;
4. server return 409;
5. UI menampilkan conflict.

**Point:** optimistic concurrency control.

## Closing Statement

> Database pusat adalah source of truth, tetapi aplikasi petugas tetap usable saat jaringan tidak stabil. Operasi yang memengaruhi status resmi selalu dikonfirmasi server.
