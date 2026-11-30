# Product Requirements Document

## 1. Ringkasan Produk

Smart Cemetery adalah aplikasi Android yang merepresentasikan TPU secara digital hingga tingkat petak. Produk memadukan location-based service, mobile computing, wireless communication, dan offline-first data synchronization.

## 2. Problem Statement

Permasalahan yang ingin diselesaikan:

1. data makam terfragmentasi;
2. masyarakat sulit menemukan lokasi makam;
3. ketersediaan lahan kurang transparan;
4. kondisi lapangan tidak selalu cepat tercermin pada data digital;
5. proses pengajuan masih manual;
6. petugas dapat berada pada area dengan jaringan tidak stabil.

## 3. Persona

### Public User

Mencari informasi makam, lokasi, ketersediaan lahan, dan mengajukan penggunaan lahan.

### Officer

Melakukan pembaruan kondisi petak/makam dari lapangan.

### Admin

Mengelola dan memverifikasi data administrasi. Pada MVP, role tersedia di backend tetapi custom dashboard belum dibuat.

## 4. User Journey Utama

### Journey A — Search Grave

1. pengguna membuka aplikasi tanpa login;
2. memasukkan nama/nomor petak/blok/TPU;
3. backend menjalankan pencarian;
4. hasil ditampilkan;
5. pengguna membuka detail;
6. pengguna membuka peta atau navigasi.

### Journey B — Apply for Plot

1. pengguna login;
2. memilih TPU;
3. memilih blok;
4. mengisi data pemohon;
5. mengunggah dokumen;
6. mengirim pengajuan;
7. backend memeriksa ketersediaan;
8. backend memilih satu petak available;
9. petak diubah menjadi reserved dalam transaksi yang sama;
10. pengajuan berstatus submitted;
11. admin memproses;
12. jika rejected, petak kembali available;
13. jika approved, petak tetap reserved sampai pemakaman dikonfirmasi;
14. petugas mengubah petak menjadi occupied ketika kejadian aktual terjadi.

### Journey C — Officer Offline Update

1. petugas login saat pernah online;
2. membuka data yang sudah dicache;
3. memperbarui petak;
4. mengambil foto;
5. aplikasi menyimpan operasi di SQLite;
6. UI menampilkan Pending Sync;
7. saat server dapat dihubungi, operasi dikirim;
8. server memeriksa idempotency key dan version;
9. server menyimpan perubahan;
10. mobile mengubah status menjadi Synced.

## 5. User Stories

### Public

- Sebagai pengguna, saya ingin mencari nama secara parsial agar tidak harus mengetahui nama lengkap.
- Sebagai pengguna, saya ingin melihat lokasi makam di peta.
- Sebagai pengguna, saya ingin melihat petak tersedia.
- Sebagai pengguna, saya ingin membuka Google Maps untuk menuju pintu masuk TPU.
- Sebagai pengguna, saya ingin diarahkan di dalam TPU menuju blok/petak.
- Sebagai pengguna terautentikasi, saya ingin mengajukan lahan.
- Sebagai pemohon, saya ingin melihat status pengajuan.

### Officer

- Sebagai petugas, saya ingin melihat data TPU ketika jaringan lemah.
- Sebagai petugas, saya ingin menyimpan perubahan tanpa koneksi.
- Sebagai petugas, saya ingin melihat mana perubahan yang belum tersinkron.
- Sebagai petugas, saya ingin mendapat peringatan bila data saya konflik dengan versi server.

### Admin

- Sebagai admin, saya ingin menyetujui atau menolak pengajuan.
- Sebagai admin, saya ingin semua perubahan penting tercatat pada audit log.

## 6. Product Rules

- data pusat adalah status resmi;
- UI publik tidak boleh menampilkan data pribadi pemohon;
- reservasi petak tidak boleh diputuskan oleh mobile;
- satu petak tidak boleh memiliki dua active reservation;
- satu petak memiliki maksimal satu makam aktif dalam MVP;
- status `Occupied` hanya diberikan setelah konfirmasi kondisi aktual;
- draft offline tidak menjamin petak tersedia;
- setiap operasi offline memiliki operation ID;
- version mismatch menghasilkan conflict, bukan overwrite.

## 7. MVP Acceptance

MVP diterima bila seluruh alur pada `26_DEMO_SCENARIO.md` dapat dijalankan.
