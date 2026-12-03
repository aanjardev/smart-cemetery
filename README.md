# Smart Cemetery

Rencana MVP lokal terbaru: [tahapan A–G](docs/MVP_LOCAL.md).
GPS dan skema petak memakai koordinat sintetis; bukan panduan navigasi lapangan.
Setup Auth lokal: [panduan dan status kendala](docs/LOCAL_AUTH.md).
Tahap B belum terverifikasi pada Supabase nyata: Docker read-only setelah drive
penuh, restart ditunda pengguna. Tahap C–G belum dimulai. APK tersedia masih tahap A.

Fondasi MVP Android berdasarkan [indeks dokumen sumber](docs/00_INDEX.md).
Rancangan pengerjaan lengkap: [IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md).

## Status setup

Sudah dibuat: PostgreSQL/PostGIS, migration dengan checksum, seed dummy yang aman
diulang, tujuh endpoint publik, serta Flutter untuk daftar/detail TPU, ketersediaan,
petak, pencarian dan detail makam. API memakai Express 5 + TypeScript, request ID,
error JSON konsisten, `/health`, dan `/ready`.

Navigasi demo tersedia: graph publik (7 node, 6 jalur, 4 akses blok), Dijkstra
dari titik awal manual atau GPS yang memenuhi batas akurasi/jarak, serta Google
Maps eksternal dengan fallback browser. GPS native belum diuji pada perangkat.
Koordinat sintetis memerlukan konfirmasi simulasi sebelum membuka aplikasi peta.
Skema jalur/petak tersedia di dalam aplikasi, dapat digeser/diperbesar. Graph,
detail TPU, dan seluruh halaman petak disimpan bersama di storage privat Android.
Format cache lama tetap terbaca tanpa petak. Menu **Navigasi tersimpan** pada
beranda dapat dibuka saat offline, termasuk setelah restart aplikasi; label cache
dan waktu pembaruan selalu terlihat. Cache petak memuat status snapshot, bukan
status terbaru. Pencarian tetap memerlukan server. Format cache baru belum diuji
setelah restart Android; tes emulator terdahulu memakai format graph/detail TPU.

Kode autentikasi Supabase/profile/session tersedia, tetapi stack nyata belum
berhasil dijalankan. Belum dibuat: Google Maps SDK, workflow pengajuan/reservasi,
upload privat, SQLite, dan sinkronisasi petugas. Tabel administrasi mendukung seed;
profile fixture bukan akun login. Akun Auth demo belum dibuat.
Detail hasil pemeriksaan mesin ada di [SETUP_STATUS.md](docs/SETUP_STATUS.md).

## Prasyarat

- Node.js 22.18+; Node.js 24 LTS disarankan untuk tim.
- Docker Desktop dengan Linux containers aktif, atau PostgreSQL 17 + PostGIS.
- Flutter stable dengan Dart 3.12.2+ serta Android SDK/JDK dari Android Studio.
- Emulator Android atau device fisik untuk menjalankan aplikasi.

Folder di bawah XAMPP hanya lokasi penyimpanan. Apache/PHP/MySQL tidak dipakai.

## Setup lokal Windows

Jalankan perintah dari root repository menggunakan PowerShell.

1. Buat konfigurasi jika `.env` belum ada. File lokal mesin ini sudah dibuat dengan password acak.

   ```powershell
   Copy-Item .env.example .env
   ```

   Ganti `replace_with_random_local_password` di **POSTGRES_PASSWORD dan DATABASE_URL**
   dengan nilai sama. Jika password mengandung karakter khusus, URL-encode bagian password
   pada `DATABASE_URL`. Jangan menimpa `.env` yang sudah berisi konfigurasi sendiri.

2. Pasang dependency, jalankan database, lalu migration.

   ```powershell
   npm.cmd ci
   npm.cmd run db:up
   docker compose ps
   npm.cmd run db:migrate
   npm.cmd run db:seed
   ```

   Tunggu database berstatus `healthy` sebelum migration. Seed hanya menerima
   `NODE_ENV=development`, tidak menghapus data, dan tidak menimpa perubahan yang ada.
   Port host database `55432`;
   volume `postgres_data` menyimpan data antar restart. `db:down` hanya menghentikan
   service. Perubahan password `.env` tidak mengubah password database pada volume lama.

3. Jalankan API di terminal pertama.

   ```powershell
   npm.cmd run dev
   ```

4. Periksa API di terminal kedua.

   ```powershell
   Invoke-RestMethod http://localhost:3000/health
   Invoke-RestMethod http://localhost:3000/ready
   ```

   `/health` menghasilkan `{"status":"ok"}` meski database mati.
   `/ready` menghasilkan `{"status":"ready"}` jika database, PostGIS, dan tabel makam tersedia;
   kegagalan dependency menghasilkan HTTP 503.

5. Jalankan mobile pada Android Emulator.

   Aktifkan emulator lewat Android Studio; `flutter emulators` menampilkan pilihan
   yang tersedia. Device fisik juga dapat dipakai.

   ```powershell
   Set-Location apps/mobile
   flutter pub get
   flutter emulators
   flutter devices
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
   ```

   Untuk device fisik, ganti `10.0.2.2` dengan IP LAN komputer dan gunakan Wi-Fi sama.
   Izinkan port 3000 pada Windows Firewall hanya untuk jaringan privat jika dibutuhkan.
   API mendengarkan `0.0.0.0` agar device bisa terhubung; database tetap localhost.
   Beranda menampilkan **Demo Cemetery Campus**. Buka **Cari makam**, masukkan
   `Siti`, tekan **Cari**, lalu buka detail hasil. Detail TPU menampilkan lima
   status ketersediaan serta daftar petak per blok. Koordinat masih sintetis.
   Buka **Rute internal demo** dari detail TPU, atau **Rute ke akses blok**
   dari detail makam. Pilih titik awal dan blok; urutan node serta jarak jalur
   dihitung di mobile. **Buka di Google Maps (demo)** memakai aplikasi Maps
   Android atau browser tanpa API key. Jalur ini bukan jalur kampus sebenarnya.

## Verifikasi

Dari root:

```powershell
npm.cmd run check
npm.cmd test
npm.cmd run test:integration
npm.cmd run build
```

Dari `apps/mobile`:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

APK lokal: `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`.
Build default memakai API Android Emulator `http://10.0.2.2:3000/api/v1`.
Untuk perangkat fisik, build ulang dengan `--dart-define=API_BASE_URL=http://<IP-LAN>:3000/api/v1`.

Tes integrasi membuat database sementara `smart_cemetery_test_<acak>` menggunakan
koneksi `DATABASE_URL`, menjalankan migration/seed, lalu menghapus **hanya database tes
tersebut**. User database memerlukan izin `CREATE DATABASE`; Compose lokal sudah
memenuhinya. Jangan menunjuk perintah tes integrasi ke database hosted yang tidak
mengizinkan database sementara. Database development tidak dibersihkan oleh tes.

Tes Flutter memakai HTTP lokal untuk transport dan fixture terkontrol untuk alur UI,
termasuk retry, pagination, dan respons yang datang terlambat.
Build Android membatasi heap Gradle 2 GB, dua worker, dan kompilasi Kotlin dalam
proses Gradle agar tidak membuat banyak JVM pada mesin dengan RAM terbatas.

## Konfigurasi dan keamanan

- `.env` hanya untuk backend/Compose; `.env.example` boleh dicommit.
- `DATABASE_URL` dipakai migration dan API; koneksi hosted harus mengikuti TLS provider.
- Supabase belum diintegrasikan; nilai kosong boleh untuk bootstrap. Jangan mengisi key
  palsu atau melewati verifikasi JWT untuk mengaktifkan fitur protected.
- Mobile menerima `API_BASE_URL` melalui `--dart-define`; release wajib HTTPS.
- HTTP lokal diizinkan hanya pada manifest Android debug.
- Service role key, password database, dan JWT secret tidak boleh masuk aplikasi mobile.
- Google Maps key ditambahkan saat tahap peta, dibatasi package Android + SHA certificate.

## Struktur

```text
apps/mobile/           Flutter Android
services/api/src/      API publik, query/service, dan migration/seed runner
services/api/test/     Bootstrap dan integrasi PostGIS terisolasi
database/migrations/  Extension serta schema domain versioned
database/seeds/       Data simulasi deterministik
docs/                  Salinan docs sumber + rancangan dan status setup
```

Tambahkan modul dan dependency ketika fiturnya dikerjakan. Untuk API hasil build:
`npm.cmd run build` lalu `npm.cmd start`. Bootstrap tidak melakukan deployment cloud.
