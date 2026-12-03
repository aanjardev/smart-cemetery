# Rancangan Implementasi Smart Cemetery

Keputusan terbaru dan status pelaksanaan: [MVP demo lokal A–G](MVP_LOCAL.md).
Rancangan historis di bawah tidak lagi menentukan pilihan SDK Maps, staging,
atau reset development. Auth lokal dan kendala runtime: [LOCAL_AUTH.md](LOCAL_AUTH.md).

Tanggal: 30 November 2026. Acuan: seluruh dokumen `00_INDEX.md` sampai
`28_GIT_WORKFLOW.md`, `DECISION_LOG.md`, dan enam ADR. Dokumen sumber disalin
dengan isi asli; indeks ditambah tautan setup lokal. Dokumen ini menerjemahkan
kebutuhan menjadi urutan pekerjaan.

## 1. Hasil yang dituju

MVP Android pada satu lokasi kampus dengan data dummy, tetap mendukung banyak TPU.
Alur akhir: pencarian publik, peta/navigasi, pengajuan online dengan reservasi server,
pembaruan petugas offline, reconnect tanpa duplikasi, dan konflik versi yang terlihat.
Dashboard admin, pembayaran, IoT, iOS, Saved Graves, dan analytics di luar MVP.

## 2. Arsitektur dan batas tanggung jawab

```mermaid
flowchart LR
    Android[Flutter Android] <--> Local[(SQLite cache dan queue)]
    Android --> Auth[Supabase Auth]
    Android --> Maps[Google Maps]
    Android --> API[Express API /api/v1]
    API --> DB[(PostgreSQL + PostGIS)]
    API --> Storage[Private object storage]
    API --> JWT[Verifikasi JWT dan profile server]
```

| Bagian | Pilihan | Aturan |
|---|---|---|
| Mobile | Flutter Android | UI Indonesia; domain operation hanya melalui backend |
| State | StatefulWidget pada bootstrap; Riverpod saat state fitur dibutuhkan | Satu pilihan state fitur; jangan menambah Bloc bersamaan |
| Data lokal | SQLite saat tahap petugas | Cache, draft, graph, queue; bukan status resmi |
| API | Express 5, TypeScript strict | Boundary validation, service untuk aturan bisnis/transaksi |
| Database | PostgreSQL 17, PostGIS SRID 4326, pg_trgm, citext | Constraint, spatial index, optimistic concurrency |
| Auth | Supabase Auth + backend JWT verification | Role dari profile server, bukan input mobile |
| File | Supabase Storage private | Signed URL singkat setelah ownership/scope check |
| Peta | Google Maps SDK + external intent | Dijkstra lokal; GPS hanya perkiraan area petak |
| Local runtime | npm workspace + Docker Compose | Tidak bergantung Apache atau MySQL XAMPP |

Dependency bootstrap hanya Express, pg, TypeScript, dan type definitions.
Development/test memakai dukungan TypeScript native Node.js 22.18+.
Validator, JWT library, SDK Supabase, SQLite, serta plugin Flutter ditambahkan saat
fitur terkait mulai dikerjakan. Folder controller/service/repository dibuat per
modul yang sudah memiliki tanggung jawab; tidak menyiapkan file kosong.

## 3. Tahapan dan kriteria selesai

| Tahap | Pekerjaan | Bergantung | Bukti selesai |
|---|---|---|---|
| 0 — Fondasi | Monorepo, env, Flutter Android, Express, health/readiness, extension migration | Toolchain lokal | Check/build/test lulus; migration dan `/ready` lulus pada DB nyata |
| 1 — Data publik | Migration hierarchy + grave, seed dummy, cemetery/detail, availability, search, plots, graph | 0 | Cari `Siti` tanpa login, pagination valid, semua status dihitung eksplisit, tanpa PII |
| 2 — Peta dan navigasi | Google Maps, plot/block, Haversine, external intent, Dijkstra graph cache | 1 + koordinat kampus | External map terbuka; shortest path sesuai graph; label lokasi perkiraan |
| 3 — Identitas | Supabase login/register, profile server, JWT signature/issuer/audience/expiry, role + assignment | 1 + proyek Supabase | Token invalid 401; role salah/scope salah 403; user tidak dapat menaikkan role |
| 4 — Pengajuan | Draft, validasi NIK, private upload, submit transaction, review admin, reservation | 3 | Submit/reject/approve benar; dua request untuk satu petak hanya satu berhasil |
| 5 — Petugas offline | Snapshot scoped, SQLite schema, edit grave/plot, evidence, persistent local queue | 3 + kontrak operasi tahap 4 | Airplane mode tetap bisa simpan; restart tidak menghilangkan operasi/foto |
| 6 — Sinkronisasi | Idempotency, payload hash, OCC, upload dependency, backoff, conflict UI | 4–5 | Retry tidak menggandakan mutation; stale version 409; konflik perlu aksi manual |
| 7 — Demo | Tes end-to-end, reset development aman, build Android, staging HTTPS, rehearsal | 1–6 | Semua skenario `26_DEMO_SCENARIO.md` selesai tanpa edit DB manual |

Prioritas pertama sesudah fondasi: vertical slice **seed → GET cemetery → search →
hasil mobile**. Peta bisa berjalan paralel secara urutan pekerjaan setelah kontrak
data publik stabil, tetapi reservasi dan queue wajib menunggu kontrak versi/otorisasi.
Tidak ada target tanggal rekaan sebelum kapasitas tim dan lokasi kampus diketahui.

## 4. Rancangan data dan migration

Migration `001_extensions.sql` hanya mengaktifkan extension. Migration berikutnya:

| Kelompok | Tabel | Constraint/index penting |
|---|---|---|
| Hierarki | cemeteries, zones, blocks, plots, graves | Relasi multi-TPU, unique block/plot number, satu grave aktif per plot |
| Identitas | users, officer_assignments, admin_assignments | auth_user_id unik; assignment mengendalikan scope cemetery |
| Administrasi | applications, reservations, attachments | Satu active reservation per plot; application–block–cemetery konsisten |
| Sinkronisasi | sync_operations, audit_logs | operation_id unik, actor + request hash, hasil tersimpan, audit dalam transaksi |
| Navigasi | navigation_nodes, navigation_edges | Node/edge satu cemetery, jarak positif, relasi akses block/plot ke node |

`admin_assignments` dan relasi akses tujuan navigasi melengkapi kebutuhan scope/rute
yang belum dirinci pada logical schema sumber; belum dibuat pada bootstrap.
Gunakan composite FK atau validasi transaksi untuk mencegah relasi lintas cemetery.
Enum API uppercase; reservation status internal mengikuti `active/released/completed`
pada schema sumber. `version >= 1`; update diterima menaikkan versi dan `updated_at`.
`timestamptz` untuk waktu; tanggal pemakaman tetap `date`.

Index: GIN trigram nama, GiST lokasi, `(block_id,status)`, application owner + waktu,
partial unique active grave, dan partial unique active reservation. Invariant lintas
tabel (RESERVED memiliki reservation; OCCUPIED memiliki grave) dijaga transaksi
service serta integration test, bukan diasumsikan tercakup foreign key biasa.

Migration runner melakukan checksum, lock migration, dan rollback satu batch jika
gagal. Jangan mengedit SQL yang sudah diterapkan bersama; buat migration baru.

## 5. Kontrak API

Base domain route `/api/v1`; `/health` dan `/ready` berada di root.
Success `{data,meta}`, error `{error:{code,message,details}}`; `X-Request-ID` pada respons.
Pagination `page=1&limit=20`, batas `limit=100`. UUID, enum, panjang string, filter,
dan ukuran payload divalidasi sebelum query; seluruh SQL input memakai parameter.

| Akses | Endpoint berikutnya | Pemeriksaan |
|---|---|---|
| Publik | GET /cemeteries, /cemeteries/:id, /cemeteries/:id/availability | Aktif; agregasi status sebenarnya |
| Publik | GET /search/graves, /graves/:id, /blocks/:id/plots | Hanya visibility publik dan field whitelist |
| Publik | GET /cemeteries/:id/navigation-graph | Graph aktif dan relasi tujuan valid |
| User/admin | POST /applications/drafts, PATCH /applications/:id/draft | Ownership, cemetery/block, validasi data |
| User/admin | POST /applications/:id/submit, GET /applications, GET /applications/:id | Online, ownership/scope, state transition |
| Petugas/admin | GET /officer/cemeteries/:id/snapshot, POST /sync/operations | Assignment, operation identity, baseVersion, bukti |
| Terautentikasi | POST /uploads/presign | Owner/category/MIME/ukuran; private bucket |
| Admin | PATCH /admin/applications/:id/status, POST /admin/officers | Scope cemetery; audit; role tidak dipercaya dari client |

Field publik maksimum: ID makam, nama almarhum, cemetery/zone/block, nomor plot,
tanggal pemakaman, lokasi. NIK, telepon, alamat pemohon, identity document, dan
administrative attachment tidak ikut serialisasi. Address cemetery boleh tampil;
alamat pemohon tetap private. `public_note` tidak diekspos pada MVP agar whitelist
sesuai batas paling ketat `04_NON_FUNCTIONAL_REQUIREMENTS.md`.

## 6. Reservasi dan keputusan workflow

1. Lock application milik pemohon dan periksa status; repeated submit yang sudah
   berhasil mengembalikan reservasi sama, tanpa memilih plot lain.
2. Periksa block aktif dan milik cemetery yang dipilih. Pilih AVAILABLE dengan
   `ORDER BY plot_number ASC FOR UPDATE SKIP LOCKED LIMIT 1`.
3. Dalam transaksi sama: plot menjadi RESERVED + version naik, reservation active,
   application SUBMITTED, dan audit ditulis. Gagal satu langkah membatalkan semua.
4. Tidak ada kandidat: HTTP 409 `PLOT_NOT_AVAILABLE`. Jangan mengunci plot di mobile.
5. Reject: lock entitas terkait, release reservation, plot AVAILABLE, version naik,
   application REJECTED, audit. Approve tetap RESERVED.
6. Konfirmasi pemakaman: petugas berwenang membuat grave aktif, plot OCCUPIED,
   reservation completed, version naik, dan audit dalam transaksi sama.

Gunakan urutan lock konsisten pada semua service untuk membatasi deadlock.
Transition: DRAFT → SUBMITTED → UNDER_REVIEW → APPROVED/REJECTED/NEED_REVISION.
NEED_REVISION mempertahankan reservasi; submit ulang memakai reservasi sama.
Pengajuan REJECTED tidak dibuka ulang; buat draft baru. Cancellation/expiry belum
punya enum resmi pada docs, sehingga tidak ditambah pada MVP awal.

## 7. Offline dan sinkronisasi

SQLite menyimpan cache, graph, draft, pending_operations, dan pending_uploads.
Simpan perubahan lokal + pending operation dalam satu transaksi SQLite. Foto disalin
ke penyimpanan aplikasi yang persisten, bukan hanya direktori sementara kamera.

- Operation ID dibuat sekali; kirim actor, entity/action/payload/baseVersion secara
  konsisten. Server menghitung hash payload kanonis dan memeriksa actor.
- ID sama + payload sama: hasil tersimpan dikembalikan. ID sama + payload/actor berbeda:
  tolak; jangan membocorkan hasil operasi actor lain.
- Idempotency record, mutation, versi baru, dan audit masuk transaksi sama; request
  concurrent dengan operation ID sama hanya menghasilkan satu mutation efektif.
- Upload bukti selesai sebelum operation yang merujuk attachment dikirim.
  Submit application tetap wajib online.
- Queue per entitas berurutan. Mutation berikutnya hanya memakai versi hasil operasi
  sebelumnya yang sudah dikonfirmasi; jangan menebak versi server dari edit lokal.
- Retry network/5xx: 2, 4, 8, 16, 32, maksimum 60 detik + jitter. 400/403/409/413
  perlu perhatian; 401 refresh session atau login, tanpa loop retry agresif.
- `UPDATE ... WHERE id=$1 AND version=$2`; versi berbeda menghasilkan 409.
  Tampilkan lokal vs server; pengguna memuat ulang lalu mengulang perubahan bila perlu.
- App restart memulihkan SYNCING yang belum dikonfirmasi menjadi PENDING dengan
  operation ID sama. Logout/pergantian akun tidak boleh mengirim queue akun lama.

Evidence diwajibkan untuk konfirmasi OCCUPIED dan perubahan yang dijadikan bukti
kondisi lapangan; matriks final kategori bukti ditetapkan saat tahap petugas sebelum
endpoint mutation diaktifkan.

## 8. Seed dan penerimaan

Seed tahap 1: satu Demo Cemetery Campus, dua zone, empat block, 32 plot, 12 grave
fiktif, campuran lima status. Seed tambahan tahap 3–4: akun user/officer/admin lewat
proses Auth yang sah serta application DRAFT/UNDER_REVIEW/APPROVED/REJECTED.
Jangan membuat profile seolah-olah dapat login tanpa auth user sebenarnya.
Setiap plot RESERVED pada seed memiliki reservation active; OCCUPIED memiliki grave.

Koordinat lokasi kampus belum diberikan. Gunakan fixture koordinat sintetis berlabel
jelas untuk tes, lalu ganti dengan survei lokasi pedestrian aman sebelum demo lapangan.
Graph: entrance, 2–4 intersection, empat block access. Tombol reset hanya development,
dengan target DB eksplisit dan penolakan pada staging/production; belum dibuat.

Tes wajib sebelum demo:

- Dua submit concurrent untuk satu plot: satu berhasil, satu 409, tanpa reservation ganda.
- Submit ulang application sama mengembalikan reservation sama.
- Reject melepas petak; approve tidak langsung OCCUPIED.
- Operation duplikat dan retry setelah timeout tidak menggandakan mutation.
- Operation ID sama dengan payload berbeda ditolak; stale version menghasilkan 409.
- Officer lintas assignment 403; user lain tidak bisa membaca application pemohon.
- Public response bebas PII; dokumen private tidak dapat diakses tanpa otorisasi.
- Queue/foto bertahan setelah restart; airplane mode dan reconnect berhasil.
- Graph A–B=5, A–C=10, B–C=2 menghasilkan A–B–C sejauh 7.
- Search p95 <1,5 detik, detail p95 <1 detik, Dijkstra <200 ms pada perangkat demo.

## 9. Status implementasi tahap 1

Hierarchy dan tabel pendukung seed, data dummy, enam endpoint publik, serta Flutter
untuk browse/search/detail sudah dibuat. Seed RESERVED memiliki reservation aktif;
profile dummy tidak dianggap akun Auth. Navigasi graph/peta, Auth, workflow reservasi,
upload, dan queue tetap tahap berikutnya. Kontrak publik aktual tercatat pada
`09_API_SPECIFICATION.md`; hasil verifikasi aktual pada `SETUP_STATUS.md`.
Tidak ada resource cloud dibuat dan perubahan tahap 1 belum dicommit/push otomatis.

## 10. Kelanjutan: navigasi demo (1 Desember 2026)

Koordinat demo dipertahankan sesuai pilihan pengguna. Migration `003_navigation.sql`
menambah graph dua arah dan relasi akses blok dengan composite FK antar-TPU.
Seed navigation terpisah dijalankan dalam transaksi seed yang sama tanpa overwrite.
Endpoint `GET /cemeteries/:id/navigation-graph` menampilkan graph aktif.
Flutter menyediakan Dijkstra, Haversine, titik awal manual, tujuan akses blok,
serta Maps eksternal melalui Android intent dengan fallback browser tanpa API key.

Tahap 2 belum selesai penuh: Google Maps SDK, GPS otomatis,
dan survei jalur kampus masih belum tersedia. Kelanjutan menambah skema jalur
Flutter dan snapshot graph/detail TPU persisten di storage privat Android;
menu Navigasi tersimpan dapat dibuka setelah restart tanpa koneksi.
koordinat/jalur sintetis selalu diberi label demo dan bukan arahan lapangan.
Auth dan mutation tetap tahap berikutnya. Perubahan tetap lokal tanpa commit/push.
