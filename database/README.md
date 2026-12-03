# Database

PostgreSQL 17 + PostGIS; local Docker Compose berada di root repository.

```powershell
npm.cmd run db:up
npm.cmd run db:migrate
npm.cmd run db:seed
```

Migration runner memakai `DATABASE_URL` dari `.env`, transaksi, advisory lock, dan
checksum SHA-256 pada `schema_migrations`. Jalankan dari root melalui npm script.
Migration `001_extensions.sql` mengaktifkan `postgis`, `pg_trgm`, dan `citext`.
Migration `002_public_domain.sql` membuat hierarchy, grave, serta tabel pendukung
users/application/reservation, index, dan constraint relasi. Migration dapat dijalankan ulang tanpa menerapkan
SQL yang sudah tercatat. SQL yang berubah setelah diterapkan ditolak.
Migration `003_navigation.sql` menambah node/jalur pedestrian dua arah dan
akses blok. Composite FK menjaga graph dan blok tetap dalam TPU yang sama;
jarak harus positif/finite dan edge terbalik tidak boleh terduplikasi.

Untuk database hosted, isi URL sesuai provider termasuk opsi TLS yang diwajibkan.
Tidak perlu Docker bila `DATABASE_URL` menunjuk PostgreSQL/PostGIS lain. User migration
harus berhak mengaktifkan extension. Backend nantinya memakai user dengan izin minimum.

`npm.cmd run db:down` menghentikan service dan mempertahankan volume data.
Seed hanya development, transaksional, ber-ID tetap dan `ON CONFLICT DO NOTHING`:
1 cemetery, 2 zone, 4 block, 32 plot, 12 grave fiktif, 3 profile tanpa auth account,
4 application, dan 2 reservation active. Distribusi plot: 14/2/12/2/2 untuk
AVAILABLE/RESERVED/OCCUPIED/RESTRICTED/INACTIVE. Koordinat seluruhnya sintetis.
Menjalankan seed ulang tidak menimpa edit dan tidak menggandakan data.
Tidak ada perintah reset destruktif.
Seed `navigation.sql` ikut transaksi yang sama: 7 node sintetis, 6 edge
dengan jarak PostGIS, dan 4 akses blok; bukan hasil survei jalur kampus.

`npm.cmd run test:integration` membuat dan menghapus database tes bernama acak;
tidak membersihkan database development. Izin `CREATE DATABASE` dibutuhkan.
Rancangan tabel: [08_DATABASE_SCHEMA.md](../docs/08_DATABASE_SCHEMA.md).
