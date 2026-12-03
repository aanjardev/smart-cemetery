# Supabase Auth lokal — tahap B sedang dikerjakan

CLI dipin ke 3.4.0. Konfigurasi `supabase/config.jsonc` mengaktifkan Auth,
Storage, gateway, database internal, dan mail viewer. Realtime, Studio,
Edge Functions, analytics, image proxy, pooler, dan Data API tidak dijalankan.
Database internal Supabase port 54322 berbeda dari database domain port 55432.
Tidak ada foreign key lintas database; `users.auth_user_id` menyimpan UUID Auth.

## Status pemeriksaan

Unduhan image pertama gagal setelah drive C penuh dan Docker menjadi read-only.
Unduhan dihentikan. Sekitar 1,5 GB intermediate build proyek dibersihkan;
APK tahap A dipertahankan. Pengguna memilih **menunda restart Docker**.
Supabase belum berhasil hidup; akun Auth demo belum dibuat; migration
`004_identity.sql` belum diterapkan pada database development. Tes integrasi
terbaru gagal `ECONNREFUSED` pada localhost:55432. Tidak ada volume yang dihapus.

Pemeriksaan lanjutan masih menemukan PostgreSQL `ECONNREFUSED`. `docker exec`
menyatakan container tidak berjalan meskipun daftar Docker masih menampilkan
healthy. Ruang C terakhir sekitar 515 MiB. Tidak ada restart atau unduhan ulang.

`auth:start` sekarang menolak memulai bila volume workspace memiliki ruang kosong
kurang dari **8 GiB**. Pemeriksaan dilakukan sebelum log/CLI/container dibuat.
Konfigurasi `.env` ditulis atomik melalui file sementara di direktori yang sama;
input invalid atau assignment env ganda yang ambigu mempertahankan file lama.
File sementara secret juga mengikuti pola yang diabaikan Git.

Kode JWT/profile/session tersedia, tetapi verifikasi Auth nyata, mail viewer,
penyimpanan Android, dan build Android dengan dependency baru masih tertunda.
Hasil terbaru ada pada [status setup](SETUP_STATUS.md).

## Menjalankan setelah penyimpanan dan Docker pulih

1. Sediakan minimal 8 GiB ruang kosong pada volume workspace sebelum `auth:start`. Jika data Docker berada di volume lain, pastikan volume itu juga cukup. Hindari menjalankan unduhan, Gradle, dan emulator bersamaan. Docker masih perlu dipulihkan; restart tetap ditunda sesuai pilihan pengguna.
2. Jalankan `npm run db:up`, lalu `npm run db:migrate` dua kali. Migration 001–003 tetap utuh; migration 004 menambahkan assignment.
3. Jalankan `npm run auth:start`. Log privat ada di `.local/supabase-start.log`; CLI tidak mencetak secret ke output npm.
4. Jalankan `npm run auth:configure`. Perintah ini mengambil konfigurasi CLI lokal dan memperbarui `.env`, serta `.local/mobile-emulator.json`. Jangan memasukkan kedua file ini ke Git.
5. Isi `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD`, dan `DEMO_PASSWORD` dalam `.env` lokal. Password bootstrap minimal 12 karakter.
6. Jalankan `npm run auth:bootstrap -- admin` untuk admin awal. Jalankan `npm run auth:bootstrap -- demo` untuk akun user/officer/admin demo. Akun yang sudah ada tidak dihapus atau diganti passwordnya.
7. Jalankan `npm run dev`. Flutter dari `apps/mobile`: `flutter run --dart-define-from-file=../../.local/mobile-emulator.json`.

Demo memakai `user@smart-cemetery.test`, `officer@smart-cemetery.test`, dan
`admin@smart-cemetery.test`; password berasal dari `DEMO_PASSWORD` lokal.
Officer/admin demo ditugaskan ke TPU fixture. Profile fixture lama dengan
`auth_user_id IS NULL` tidak berubah dan tetap tidak bisa login.

`npm run auth:stop` menghentikan stack Supabase dan mempertahankan volume.
Tidak ada reset database development atau perintah prune.

## URL dan email

| Pemakai | API domain | Supabase |
|---|---|---|
| Backend/host | http://127.0.0.1:3000/api/v1 | http://127.0.0.1:54321 |
| Emulator Android | http://10.0.2.2:3000/api/v1 | http://10.0.2.2:54321 |
| Perangkat fisik | http://IP-LAN-HOST:3000/api/v1 | http://IP-LAN-HOST:54321 |

Untuk perangkat fisik, salin JSON emulator menjadi file privat lain lalu ganti
dua URL dengan IP LAN komputer. Perangkat dan komputer harus saling terhubung.
Port binding/firewall Supabase pada LAN belum diverifikasi. Jangan membuka
database atau mail viewer ke jaringan publik.

Issuer JWT tetap **http://127.0.0.1:54321/auth/v1**, termasuk token yang diminta
dari emulator/perangkat fisik. Backend memakai `JWT_ISSUER` tersebut, audience
`authenticated`, dan algoritma **HS256** dengan `JWT_SECRET` CLI lokal.
Tidak ada fallback algoritma atau penerimaan service-role token sebagai user.
`auth:configure` menolak status CLI yang tidak memuat secret yang dibutuhkan;
kecocokan signing default CLI ini masih perlu diperiksa pada stack nyata.

Registrasi mengirim email verifikasi. Buka **http://127.0.0.1:54324** di komputer,
ikuti tautan email, lalu kembali ke aplikasi dan login. Verifikasi tidak otomatis
login pada aplikasi. Akun bootstrap memakai Auth admin API lokal dengan email
confirmed; public registration selalu membuat profile domain role `user`.

## Session dan otorisasi

Menu Akun menyediakan daftar/login, refresh, role/assignment, dan logout.
Riverpod menyimpan state lintas layar. Token/profile disimpan memakai
`flutter_secure_storage`, dengan reset otomatis storage saat error dimatikan.
Backup Android dinonaktifkan. Namespace session mencakup URL domain dan Auth.

Refresh yang bersamaan memakai satu permintaan; token hasil rotasi disimpan
sebelum dipakai kembali. Logout menghapus session lokal, kemudian mencabut
refresh session server. Koneksi gagal saat logout dilaporkan tanpa mengembalikan
session perangkat. Respons login/refresh lama tidak boleh menghidupkan session
setelah logout. Cache profile tidak memberi otorisasi server.

Semua request terlindungi membaca profile aktif dan role dari database domain.
Metadata registrasi seperti `role: admin` diabaikan. Scope officer/admin harus
memiliki assignment TPU aktif. Token invalid/expired menghasilkan 401,
profile nonaktif atau role/scope salah menghasilkan 403. Public browsing
tetap tersedia tanpa login. JWT tidak langsung dicabut oleh logout; access
token yang telah diterbitkan berlaku sampai expiry, sesuai perilaku Supabase.

Target release tetap HTTPS. HTTP hanya pada manifest debug; tidak ada key
service-role atau JWT secret yang dimasukkan ke konfigurasi mobile.
