# Database

PostgreSQL 17 + PostGIS; local Docker Compose berada di root repository.

```powershell
npm.cmd run db:up
npm.cmd run db:migrate
```

Migration runner memakai `DATABASE_URL` dari `.env`, transaksi, advisory lock, dan
checksum SHA-256 pada `schema_migrations`. Jalankan dari root melalui npm script.
Migration `001_extensions.sql` mengaktifkan `postgis`, `pg_trgm`, dan `citext`;
tabel domain dan seed belum dibuat. Migration dapat dijalankan ulang tanpa menerapkan
SQL yang sudah tercatat. SQL yang berubah setelah diterapkan ditolak.

Untuk database hosted, isi URL sesuai provider termasuk opsi TLS yang diwajibkan.
Tidak perlu Docker bila `DATABASE_URL` menunjuk PostgreSQL/PostGIS lain. User migration
harus berhak mengaktifkan extension. Backend nantinya memakai user dengan izin minimum.

`npm.cmd run db:down` menghentikan service dan mempertahankan volume data.
Belum ada perintah reset/seed agar bootstrap tidak menghapus data yang sudah ada.
Rancangan tabel: [08_DATABASE_SCHEMA.md](../docs/08_DATABASE_SCHEMA.md).
