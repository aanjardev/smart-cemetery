# Status Setup Awal

Tanggal pemeriksaan: 30 November 2026, zona Asia/Jakarta.

## Dibuat

- Repository Git lokal pada branch `main`; belum ada commit.
- Salinan 36 dokumen sumber termasuk ADR; indeks ditambah tautan implementasi lokal.
- Rancangan tahapan, arsitektur, migration, kontrak API, reservasi, offline, dan tes.
- npm workspace untuk Express 5 + TypeScript strict; dependency dan lockfile tersedia.
- Development/test menjalankan TypeScript native Node.js, tanpa tsx/esbuild.
- `.env.example`, `.gitignore`, dan `.env` lokal dengan password acak yang tidak dicommit.
- Docker Compose PostgreSQL 17/PostGIS, port host `127.0.0.1:55432`, volume persisten.
- Migration extension PostGIS/pg_trgm/citext; runner transaksional + checksum.
- API `/health`, `/ready`, request ID, batas body, error JSON, dan graceful shutdown.
- Flutter Android, judul Smart Cemetery, pemeriksaan koneksi, konfigurasi API via
  `--dart-define`, izin internet, HTTP lokal khusus debug, dan HTTPS wajib release.

## Hasil verifikasi

| Pemeriksaan | Hasil |
|---|---|
| Node.js / npm / Git | Tersedia: 26.13.1 / 10.9.2 / 2.49.0.windows.1 |
| Flutter / Dart | Tersedia: 3.44.6 / 3.12.2 |
| Android SDK/JDK/license | Toolchain Android valid; SDK 36, Java 21, license diterima |
| Docker CLI/engine/Compose | Engine berhasil dimulai; Docker 29.7.2, Compose 5.5.1 |
| Dependency API | Terpasang; npm audit saat instalasi: 0 vulnerability |
| `npm.cmd run check` | Lulus |
| `npm.cmd run build` | Lulus; output `services/api/dist/` |
| `npm.cmd test` | Lulus: 1 tes mencakup konfigurasi, health, readiness, 404, JSON invalid, body terlalu besar |
| HTTP `/health` pada proses API nyata | HTTP 200, `status: ok` |
| HTTP `/ready` tanpa database | HTTP 503 sesuai kontrak |
| `docker compose config --quiet` | Lulus; konfigurasi valid |
| Migration pada PostgreSQL nyata | Belum terverifikasi; image PostGIS belum selesai diunduh |
| `flutter analyze` | Lulus, tanpa issue |
| `flutter test` | Lulus: 2 tes untuk URL dan HTTP readiness/failure |
| `flutter build apk --debug --no-pub` | Belum selesai; download Gradle 9.1.0 tertahan, APK belum dihasilkan |
| Menjalankan aplikasi pada Android | Belum dilakukan; tidak ada device/emulator Android aktif saat pemeriksaan |

Proses build APK dan Compose yang tertahan dihentikan setelah pemeriksaan agar
tidak meninggalkan tugas verifikasi berjalan tanpa batas. Proses API untuk smoke
test juga dihentikan. Docker Desktop tetap aktif. Tidak ada database/volume yang
dihapus atau resource cloud yang dibuat.

## Langkah untuk menyelesaikan verifikasi dependency

1. Pastikan unduhan Docker Hub dan distribusi Gradle dapat selesai.
2. Dari root jalankan `npm.cmd run db:up`, tunggu status `healthy`, lalu
   `npm.cmd run db:migrate` dan `npm.cmd run dev`.
3. Periksa `http://localhost:3000/ready` sampai HTTP 200.
4. Aktifkan emulator Android atau sambungkan device; dari `apps/mobile` jalankan
   `flutter build apk --debug`, lalu `flutter run` dengan `API_BASE_URL` sesuai README.

## Tahap implementasi berikutnya

Tabel domain dan seed dummy, endpoint publik, peta, Supabase Auth, reservasi,
storage, SQLite, dan sync belum dibuat. Mulai tahap 1 pada
[IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md), bukan menganggap bootstrap sebagai MVP selesai.
