# Smart Cemetery

Fondasi MVP Android berdasarkan [indeks dokumen sumber](docs/00_INDEX.md).
Rancangan pengerjaan lengkap: [IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md).

## Status setup

Sudah dibuat: monorepo, Flutter Android, Express 5 + TypeScript, request ID,
error JSON konsisten, `/health`, `/ready`, PostgreSQL/PostGIS via Docker Compose,
migration SQL dengan checksum, konfigurasi lokal, dan tes bootstrap.

Belum dibuat: tabel domain/seed, endpoint `/api/v1`, autentikasi Supabase,
Google Maps, pengajuan/reservasi, upload, SQLite, dan sinkronisasi petugas.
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
   ```

   Tunggu database berstatus `healthy` sebelum migration. Port host database `55432`;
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
   `/ready` menghasilkan `{"status":"ready"}` jika database dan PostGIS tersedia;
   kegagalan dependency menghasilkan HTTP 503.

5. Jalankan mobile pada Android Emulator.

   ```powershell
   Set-Location apps/mobile
   flutter pub get
   flutter devices
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
   ```

   Untuk device fisik, ganti `10.0.2.2` dengan IP LAN komputer dan gunakan Wi-Fi sama.
   Izinkan port 3000 pada Windows Firewall hanya untuk jaringan privat jika dibutuhkan.
   API mendengarkan `0.0.0.0` agar device bisa terhubung; database tetap localhost.
   Tombol **Periksa koneksi** membaca `/ready`; belum ada fitur domain.

## Verifikasi

Dari root:

```powershell
npm.cmd run check
npm.cmd test
npm.cmd run build
```

Dari `apps/mobile`:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

Tes API memakai HTTP lokal dan stub dependency; tes mobile memakai HTTP server lokal.
Tes tersebut tidak membuktikan koneksi PostGIS; gunakan migration dan `/ready` untuk itu.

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
services/api/src/      API bootstrap dan migration runner
services/api/test/     Pemeriksaan HTTP dan konfigurasi
database/migrations/  SQL versioned; tahap awal hanya extension
docs/                  Salinan docs sumber + rancangan dan status setup
```

Tambahkan modul dan dependency ketika fiturnya dikerjakan. Untuk API hasil build:
`npm.cmd run build` lalu `npm.cmd start`. Bootstrap tidak melakukan deployment cloud.
