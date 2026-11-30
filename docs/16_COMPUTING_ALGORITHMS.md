# Computing Processes & Algorithms

## 1. Grave Search — Server

Metode:

- PostgreSQL `ILIKE`;
- `pg_trgm`.

Fungsi:

- partial string matching.

## 2. Distance to Cemetery — Mobile

Metode:

- Haversine;
- sort ascending.

Fungsi:

- menghitung jarak garis besar dari lokasi user ke cemetery.

## 3. Internal Navigation — Mobile

Metode:

- Dijkstra.

Fungsi:

- shortest path pada pedestrian graph.

## 4. Availability — Server + Mobile Cache

Metode:

- `COUNT`;
- `GROUP BY`;
- persentase.

Fungsi:

- summary status plot.

## 5. Form Validation — Mobile + Server

Metode:

- rule-based validation.

Contoh:

- required field;
- NIK 16 digit;
- allowed MIME type;
- max file size.

Mobile memberi feedback cepat; server tetap melakukan validation ulang.

## 6. Image Processing — Mobile

Metode:

- resize dengan bilinear interpolation;
- JPEG compression.

Tujuan:

- menurunkan ukuran upload.

## 7. Synchronization — Mobile + Server

Metode:

- persistent queue;
- exponential backoff;
- idempotency;
- optimistic concurrency control.

## Placement Principle

Lakukan computing di mobile jika:

- perlu response cepat;
- dapat dilakukan dari data lokal;
- perlu tetap berjalan saat offline.

Lakukan computing di server jika:

- memengaruhi source of truth;
- membutuhkan authorization;
- membutuhkan transaksi;
- memengaruhi konsistensi antar-user.
