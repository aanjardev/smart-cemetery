# Status Implementasi Tahap 1

Status lanjutan MVP: [tahapan A–G](MVP_LOCAL.md).

## Tahap B — kode tersedia, runtime terhambat, 1 Desember 2026

Konfigurasi Supabase CLI 3.4.0 tersedia untuk Auth/Storage lokal dan mail viewer,
tanpa Studio/Realtime/Edge Functions/analytics/Data API. Script auth:start,
auth:stop, auth:configure, dan auth:bootstrap tersedia. Secret hanya ditulis ke
berkas lokal yang diabaikan Git; akun tidak dibuat lewat manipulasi tabel Auth.
Panduan dan batas konfigurasi: [Auth lokal](LOCAL_AUTH.md).

Migration baru 004 menambahkan assignment. GET /me memverifikasi JWT HS256,
signature/issuer/audience/expiry, lalu memakai profile aktif dan role server.
Registrasi selalu role user; role metadata diabaikan. Fixture NULL-auth tetap
bukan akun. Helper otorisasi memeriksa role dan assignment TPU aktif.

Flutter memiliki menu Akun untuk registrasi/login, instruksi verifikasi email,
refresh, profile/assignment, dan logout. Riverpod menyimpan state session;
flutter_secure_storage menyimpan token dengan namespace API/Auth. Backup
Android dimatikan. Penyimpanan session diserialkan agar respons lama tidak
menghidupkan akun setelah logout. Request 401 dapat refresh sekali; pergantian
akun membatalkan penggunaan respons privat lama.

Verifikasi terbaru: TypeScript, **3 tes unit API** (JWT, HTTP Auth dengan database
tiruan, bootstrap), **2 tes setup lokal**, dan build API lulus. Tes HTTP mencakup
token invalid sebelum akses DB, role metadata diabaikan, penugasan dicabut,
profile nonaktif, konflik email, serta sanitasi respons/log saat DB gagal.
Tes setup mencakup batas disk, pengulangan konfigurasi, pemeliharaan nilai env,
penolakan input/duplikasi ambigu, dan larangan secret server pada konfigurasi mobile.
Flutter analyzer tanpa issue; **18 tes Flutter
lulus**, termasuk native HTTP ke server Auth tiruan, persistence secure-storage
tiruan, refresh bersamaan, logout, respons login/refresh terlambat, dan layar akun.
Ini belum membuktikan integrasi Supabase nyata atau enkripsi pada Android.

Unduhan image memenuhi drive C (tersisa sekitar 10 MB), kemudian Docker melaporkan
metadata filesystem read-only. Unduhan dihentikan; 1,5 GB intermediate build
proyek dihapus, source/APK/volume dipertahankan. Sisa ruang terakhir sekitar
515 MiB pada pemeriksaan lanjutan. Pengguna memilih menunda restart Docker; tidak ada daemon/container lain
yang direstart. Tes integrasi terbaru gagal ECONNREFUSED ke localhost:55432,
meskipun Docker masih menampilkan container lama healthy. Migration 004 belum
diterapkan ke development. Akun Auth demo, verifikasi mail viewer, refresh nyata,
dan tes assignment terhadap stack nyata belum dijalankan.

`auth:start` kini berhenti sebelum unduhan jika disk workspace kurang dari 8 GiB;
percobaan pada 515 MiB terblokir sesuai batas itu tanpa memulai CLI/container.
`auth:configure` memvalidasi URL lokal, menolak env ambigu, dan mengganti `.env`
secara atomik agar gagal tulis tidak menimpa konfigurasi lama. Docker exec pada
container domain melaporkan container tidak berjalan; status healthy belum dapat
diandalkan sebelum engine pulih. Tidak ada reset, prune, atau restart tambahan.

APK yang tersedia masih hasil tahap A sebelum dependency Auth. Build Android
tahap B ditunda karena ruang disk. Tahap C–G belum dimulai sesuai urutan rencana.
Semua perubahan tetap lokal, tanpa commit/push.

## Tahap A — petak dan GPS, 1 Desember 2026

Skema memuat marker/nomor petak, legenda lima status, daftar per blok,
dialog informasi petak, dan sorotan tujuan dari detail makam. Rute tetap berhenti
di akses blok. Snapshot format 2 menyimpan semua halaman petak per blok;
format 1 tetap terbaca dan meminta pembaruan online untuk pengayaan petak.
Waktu snapshot tampil; status tersimpan bukan status terbaru.

GPS foreground Android native dimulai lewat tombol, meminta izin coarse/fine,
timeout 15 detik, dan dibatalkan pada penutupan layar atau background.
Izin ditolak/permanen, provider mati, timeout, serta lokasi jauh/tidak akurat
memiliki pesan dan fallback manual. Batas node otomatis: umur ≤60 detik,
akurasi ≤50 m, jarak ≤100 m. Jarak pengguna ke TPU memakai Haversine.

Verifikasi: analyzer tanpa issue, 14 tes Flutter lulus, APK debug berhasil.
TypeScript, tes bootstrap, 9 tes integrasi API, dan build API lulus.
Tes mencakup batas GPS, pembatalan/respons terlambat, fallback izin/lokasi jauh,
cache v1/v2 dan petak setelah client dibuat ulang. Dua startup emulator baru
gagal sebelum boot, termasuk dengan software rendering; adb tidak mendeteksi
device. Karena itu GPS native serta snapshot v2 setelah restart dalam mode
pesawat belum diverifikasi langsung pada Android. Tes emulator offline yang
tercatat di bawah berasal dari format cache sebelumnya. Perangkat fisik belum tersedia.

## Riwayat pemeriksaan sebelumnya

Tanggal pemeriksaan: 30 November–1 Desember 2026, zona Asia/Jakarta.
Baseline Git: initial commit `58311f9`; perubahan tahap 1 tetap lokal, belum commit/push.

## Fitur tersedia

- PostgreSQL 17 + PostGIS melalui Compose, database healthy pada localhost:55432.
- Migration extension asli dipertahankan; migration baru membuat hierarchy,
  grave, users, applications, reservations, constraint, dan index.
- Seed development transaksional dan aman diulang: 1 TPU, 2 zona, 4 blok,
  32 petak, 12 makam fiktif, 3 profile tanpa akun Auth, 4 pengajuan, 2 reservasi aktif.
- Distribusi petak: AVAILABLE 14, RESERVED 2, OCCUPIED 12, RESTRICTED 2, INACTIVE 2.
- Enam endpoint GET publik, pagination, validasi, pencarian literal dan ranking,
  response camelCase, whitelist field publik, serta error/request ID konsisten.
- Flutter: daftar/detail TPU, lima jumlah status, daftar petak per blok,
  pencarian dengan filter TPU/blok/nomor petak, pagination, dan detail makam.
- Loading, hasil kosong, retry, dan perlindungan terhadap respons lama pada hasil
  pencarian maupun daftar blok. API URL dikonfigurasi melalui `--dart-define`.
- Tidak ada dependency npm/pub baru. Gradle dibatasi heap 2 GB dan dua worker;
  Kotlin dikompilasi dalam proses untuk membatasi kebutuhan RAM.

## Hasil verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `docker compose ps` | Database healthy; binding host hanya 127.0.0.1:55432 |
| Migration dua kali | Lulus; SQL lama tidak diterapkan ulang |
| Seed dua kali | Lulus; jumlah fixture tetap dan edit yang ada tidak ditimpa |
| `/health` dan `/ready` pada proses API nyata | HTTP 200; readiness memeriksa PostGIS serta tabel grave |
| Pencarian nyata `q=Siti` | Dua hasil: Siti Contoh dan Siti Demo |
| `npm.cmd run check` | Lulus |
| `npm.cmd test` | Lulus, tes bootstrap/configuration/HTTP |
| `npm.cmd run test:integration` | Lulus, 8 tes pada database PostGIS sementara terpisah |
| `npm.cmd run build` | Lulus |
| `flutter analyze --no-pub` | Lulus; tanpa issue |
| `flutter test --no-pub` | Lulus, 8 tes transport dan alur UI |
| Gradle 9.1.0 | Unduhan selesai; checksum SHA-256 resmi cocok; resolusi plugin berhasil |
| Build APK debug | Lulus; `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk` |
| Alur pada emulator Android | Lulus pada AVD Medium_Phone_API_35: daftar/detail TPU, lima status, petak, pencarian `Siti`, dan detail makam memakai backend nyata |

Tes integrasi membuat database `smart_cemetery_test_<acak>` lalu menghapus hanya
DB tersebut. Database development tidak dibersihkan. Cakupan: checksum migration,
seed repeatability dan guard production, constraint hierarchy/uniqueness, lima
status termasuk nol, search/filter/ranking, wildcard literal, pagination, visibility,
isolasi antar-TPU, field whitelist, input invalid, dan kegagalan database HTTP 503.

Tes Flutter mencakup browse TPU/petak, pencarian Siti/detail, hasil kosong,
loading/error/retry, pagination mempertahankan filter yang sudah dikirim,
serta respons terlambat yang tidak boleh mengganti hasil baru.

APK berhasil dipasang pada emulator. Pencarian `Siti` menghasilkan Siti Contoh
dan Siti Demo; detail Siti Demo menampilkan tanggal 02/01/2025, petak A1-01,
dan koordinat sintetis. Emulator sempat mengalami System UI tidak merespons
saat startup lalu pulih; perangkat fisik belum diuji. Emulator pengujian
dimatikan setelah verifikasi untuk menghemat RAM.

## Menjalankan ulang

Dari root: `npm.cmd run db:up`, `npm.cmd run db:migrate`, `npm.cmd run db:seed`,
lalu `npm.cmd run dev`. Dari `apps/mobile`, aktifkan emulator Android dan jalankan
`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1`.
Panduan penuh: [README](../README.md); kontrak: [API specification](09_API_SPECIFICATION.md).

## Batas tahap ini

Koordinat dan seluruh data adalah simulasi. Profile dummy bukan akun login.
Peta/navigasi, Supabase Auth, workflow pengajuan/reservasi, file upload, SQLite,
dan sinkronisasi petugas belum dibuat. Tidak ada resource cloud atau deployment.

## Kelanjutan navigasi demo — 1 Desember 2026

Sesuai pilihan pengguna, lokasi tetap koordinat demo. Migration baru `003_navigation.sql`
dan seed tambahan membuat 7 node, 6 edge dua arah, serta 4 akses blok.
Endpoint ketujuh `GET /cemeteries/:id/navigation-graph` aktif, berparameter SQL,
menyaring hierarchy nonaktif, dan tidak membocorkan graph TPU lain.

Flutter menyediakan rute Dijkstra menuju akses blok dari titik awal manual,
jarak garis lurus Haversine terpisah, hasil tanpa jalur, loading/retry,
dan Google Maps eksternal dengan fallback browser melalui Android intent.
Koordinat sintetis diberi label serta konfirmasi simulasi sebelum Maps dibuka.
Bug retry `setState` yang mengembalikan Future juga diperbaiki.

Verifikasi tambahan: migration dua kali dan seed dua kali lulus;
`npm.cmd run check`, tes bootstrap, build API, dan 9 tes integrasi lulus.
`flutter analyze --no-pub` tanpa issue; 11 tes Flutter lulus, termasuk
rute A–B–C=7, rute balik, node terisolasi, nearest node, Haversine,
validasi graph, retry, serta konfirmasi/error pada pemanggilan Maps.
Endpoint graph juga diuji lewat proses API development nyata.
APK debug terbaru berhasil dibangun dengan kode Android native Maps.
Emulator Medium_Phone_API_35 berhasil memasang APK dan, setelah retry koneksi,
menampilkan rute pintu masuk demo–Simpang demo A–Akses Blok A1 sepanjang 37,8 m
(garis lurus 35,1 m). Konfirmasi simulasi tampil; tombol membuka
`com.google.android.apps.maps` dengan intent `google.navigation:q=-6.2,106.8`.
Fallback browser belum diuji pada perangkat tanpa Maps. Startup emulator sempat
mengalami ANR Pixel Launcher/System UI; pulih sebelum pengujian rute.
Perangkat fisik belum diuji. Emulator dimatikan setelah pemeriksaan.

Pada iterasi navigasi awal ini, Google Maps SDK, GPS otomatis,
cache graph persisten, dan survei jalur nyata belum tersedia.
Tidak ada dependency Flutter baru. Semua perubahan tetap lokal tanpa commit/push.

## Skema jalur dan cache persisten — 1 Desember 2026

Peta skematis Flutter menampilkan seluruh jalur dan rute terpilih bernomor,
dapat digeser/diperbesar, serta memiliki label aksesibilitas dan daftar langkah.
Skema tidak memakai basemap atau Google Maps key. Titik awal tetap manual.

Snapshot graph dan detail TPU disimpan bersama di SharedPreferences privat Android,
dengan commit atomik platform, namespace alamat API/TPU, dan batas write 2 MB.
Menu Navigasi tersimpan pada beranda dapat membaca snapshot setelah aplikasi
dimulai ulang. Koneksi gagal/HTTP 503 memakai cache valid terakhir, dengan label
offline dan waktu pembaruan; 404 atau respons invalid tidak diganti cache.
Cache rusak diabaikan, write gagal terlihat pada UI, dan tombol Perbarui jalur
mencoba server kembali. Pencarian/status petak tidak dicache.

Verifikasi: `flutter analyze --no-pub` tanpa issue, 12 tes Flutter lulus,
dan APK debug berhasil dibangun. Tes mencakup pemulihan cache setelah client
dibuat ulang, isolasi alamat API, data rusak, 404 tanpa fallback, menu tersimpan,
label offline, serta semantics skema. API/database tidak berubah pada iterasi ini.
Emulator Medium_Phone_API_35 juga lulus: buka rute saat online, pastikan
`navigation_cache.xml` tersimpan, force-stop aplikasi, aktifkan mode pesawat,
jalankan ulang, lalu buka Navigasi tersimpan. Rute 37,8 m dan skema bernomor
muncul dengan label OFFLINE serta waktu snapshot sebelumnya. Screenshot lokal:
`apps/mobile/build/cache-offline.png`. Startup emulator sempat mengalami ANR
System UI, lalu pulih. Mode pesawat dinonaktifkan dan emulator dihentikan
setelah tes. Perangkat fisik belum diuji.

Google Maps SDK, GPS otomatis, survei jalur kampus, dan offline data petugas
belum dibuat. Data tetap sintetis; cache tidak membuktikan jalur masih tersedia.
