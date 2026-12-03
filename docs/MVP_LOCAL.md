# MVP demo lokal — tahapan A–G

Acuan keputusan pengguna 1 Desember 2026. Dokumen ini menggantikan pilihan
Google Maps SDK, staging, dan reset development pada rancangan awal.
Perubahan tetap lokal; commit/push hanya atas permintaan.

| Tahap | Lingkup | Status |
|---|---|---|
| A | Skema petak, sorot tujuan, GPS foreground, cache v2 kompatibel v1 | 14 tes Flutter/analyzer/APK lulus; emulator gagal boot, GPS perangkat belum teruji |
| B | Supabase lokal Auth/Storage, JWT ketat, session aman, profile/assignment | Kode tersedia; layanan/tes integrasi terhambat Docker read-only, restart ditunda pengguna |
| C | SQLite draft per akun, dokumen lokal, upload privat tervalidasi | Belum dikerjakan |
| D | Submit/reservasi transaksional, review dan API admin | Belum dikerjakan |
| E | Snapshot petugas, edit/foto offline, queue persisten per akun | Belum dikerjakan |
| F | Idempotency, versi aggregate plot, konflik, retry, audit | Belum dikerjakan |
| G | Demo end-to-end, environment demo terpisah, APK dan dokumentasi | Belum dikerjakan |

Urutan A → B → C → D → E → F → G. Tiap tahap diverifikasi sebelum tahap berikutnya.
Database domain PostGIS tetap terpisah dari database internal Supabase.
Fixture profile dengan `auth_user_id` kosong tetap bukan akun login.

## Batas GPS dan navigasi

Pembacaan dimulai hanya lewat **Gunakan lokasi saya**, timeout 15 detik,
berhenti saat layar ditutup/aplikasi background. Node otomatis hanya jika umur
lokasi ≤60 detik, akurasi ≤50 m, dan jarak node ≤100 m. Selain itu titik awal
manual tetap dipakai. Jarak ke TPU dihitung Haversine.

Rute berhenti pada akses blok. Petak ditampilkan tanpa jalur pedestrian rekaan.
Snapshot v2 memuat seluruh halaman petak per blok, graph, detail TPU, dan waktu
pengambilan. Snapshot v1 tetap dapat dibuka tanpa petak sampai diperbarui online.
Status snapshot tidak dianggap status terbaru. Google Maps eksternal tetap ada;
SDK, key, dan koordinat survei belum dipakai.

## Batas tahap berikutnya

- Public registration hanya role user; officer dibuat admin; admin awal melalui bootstrap lokal.
- Draft tidak mereservasi petak. Server memilih AVAILABLE menurut plot_number dengan FOR UPDATE SKIP LOCKED.
- Dokumen identitas wajib saat submit. JPEG/PNG ≤4 MB, PDF ≤5 MB; bukti petugas gambar ≤4 MB.
- Dokumen privat, key UUID tanpa NIK/nama, akses berdasar pemilik atau assignment server.
- Operation ID dan hash server menjaga retry; mutasi, versi dan audit satu transaksi.
- Status umum hanya AVAILABLE/RESTRICTED/INACTIVE dengan foto; RESERVED/OCCUPIED melalui workflow khusus.
- SQLite dan session dipisah per akun; queue akun lama tidak dikirim akun baru.
- Sinkronisasi foreground/manual, konflik terlihat tanpa silent merge.

Tes integrasi memakai database terpisah. Database development tidak direset.
Target APK debug demo lokal; cloud, dashboard admin, Google Maps SDK, signing
distribusi, iOS, pembayaran, notifikasi dan exhumation di luar MVP ini.
