# Non-Functional Requirements

## Performance

- Search target: p95 < 1.5 detik pada data demo.
- Detail endpoint: p95 < 1 detik pada koneksi stabil.
- Navigasi internal pada graph demo: < 200 ms di device.
- Mobile tidak boleh menunggu upload foto untuk menyimpan draft lokal.

## Reliability

- operasi perubahan tidak boleh dibuat ganda karena retry;
- server harus idempotent untuk sync operation;
- reservation harus transactional;
- mobile menyimpan pending operation sampai server mengonfirmasi sukses.

## Offline Usability

- officer dapat membuka data yang telah dicache;
- officer dapat membuat perubahan lokal;
- pending state terlihat jelas;
- application submission tidak diperbolehkan offline;
- public user hanya dapat melihat data yang sudah tersedia di cache saat offline.

## Security

- seluruh komunikasi production/staging menggunakan HTTPS;
- JWT diverifikasi server;
- authorization dilakukan server-side;
- NIK dan dokumen tidak boleh diekspos pada endpoint publik;
- object storage private untuk dokumen administratif;
- public grave media harus memakai policy terpisah bila nanti dibutuhkan.

## Privacy

Data publik maksimum pada MVP:

- nama almarhum;
- cemetery;
- zone/block;
- nomor plot;
- tanggal pemakaman;
- koordinat/lokasi.

Data private:

- NIK pemohon;
- nomor telepon;
- alamat;
- dokumen identitas;
- attachment administratif.

## Maintainability

- domain logic tidak diletakkan pada route handler;
- database access dipisah ke repository/service layer;
- response API konsisten;
- migration database wajib versioned;
- enum domain didefinisikan satu kali.

## Battery

- high accuracy location hanya aktif saat navigasi;
- location updates dihentikan saat screen navigasi selesai;
- connectivity polling agresif dihindari;
- retry menggunakan backoff.

## Scalability

MVP hanya satu demo site, tetapi:

- setiap zone/block/plot wajib memiliki cemetery relation;
- endpoint tidak hard-code cemetery tunggal;
- query menggunakan cemetery_id saat diperlukan;
- geometry disimpan dengan SRID yang konsisten.
