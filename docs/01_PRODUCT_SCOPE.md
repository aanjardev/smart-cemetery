# Product Scope

## 1. Product Vision

Smart Cemetery menyediakan representasi digital TPU yang dapat diakses melalui perangkat Android. Sistem menghubungkan masyarakat, petugas lapangan, dan pengelola melalui backend serta database pusat.

MVP dibuat menggunakan data dummy yang dapat diuji pada lingkungan kampus. Tujuannya adalah membuktikan arsitektur dan alur sistem, bukan menggunakan data makam nyata.

## 2. Target MVP

MVP dianggap berhasil jika dapat mendemokan alur berikut:

- pengguna mencari makam dummy;
- pengguna melihat TPU, blok, petak, dan status ketersediaan;
- pengguna membuka navigasi eksternal ke lokasi demo;
- pengguna menggunakan navigasi internal ke blok/petak;
- pengguna login dan mengajukan lahan berdasarkan TPU dan blok;
- server memilih satu petak available secara atomik;
- petugas memperbarui status dan foto;
- aplikasi petugas tetap dapat menyimpan perubahan saat offline;
- perubahan tersinkron setelah koneksi kembali tersedia;
- konflik versi tidak menimpa data server secara diam-diam.

## 3. In Scope

### Public

- melihat daftar/detail TPU;
- melihat digital twin;
- mencari makam;
- melihat detail makam publik;
- melihat ketersediaan petak;
- navigasi eksternal;
- navigasi internal;
- login/register masyarakat;
- membuat dan melacak pengajuan.

### Officer

- login;
- melihat data TPU secara lengkap;
- melihat petak;
- mengubah status petak;
- menambah/memperbarui data makam;
- mengambil foto dokumentasi;
- bekerja dalam kondisi offline;
- melakukan sinkronisasi.

### Admin Backend

- role dan permission admin;
- memproses status pengajuan melalui API/backoffice development;
- mengelola data demo melalui seed/admin endpoint terbatas;
- melihat audit log melalui database/API.

## 4. Out of Scope MVP

- custom dashboard admin;
- pembayaran online;
- IoT pada makam;
- sensor fisik;
- navigasi presisi sampai batu nisan;
- iOS;
- data penduduk/dukcapil nyata;
- integrasi pemerintah;
- produksi skala kota;
- multi-language;
- Saved Graves;
- pelaporan kerusakan oleh publik;
- advanced analytics.

## 5. Demo Assumption

Satu lokasi kampus dipakai sebagai **simulated cemetery site**. Area, blok, jalur, dan petak dibuat sebagai data dummy.

Sistem harus tetap memakai nama domain asli seperti `cemetery`, `zone`, `block`, `plot`, dan `grave`, sehingga data dummy dapat diganti dengan data TPU asli.

## 6. Success Criteria

- core flow dapat selesai tanpa editing manual database saat demo;
- tidak ada double reservation pada pengujian concurrent request;
- perubahan offline tersinkron tanpa duplikasi;
- pencarian nama parsial memberikan hasil dummy yang benar;
- Dijkstra mengembalikan rute valid pada graph demo;
- seluruh screen utama Android dapat digunakan pada satu device demo;
- API memiliki response dan error model konsisten.
