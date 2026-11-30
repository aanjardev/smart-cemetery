# Functional Requirements

## Authentication

| ID | Requirement |
|---|---|
| FR-AUTH-001 | Public user dapat melihat informasi dasar tanpa login. |
| FR-AUTH-002 | Masyarakat dapat register menggunakan email dan password. |
| FR-AUTH-003 | Masyarakat harus login sebelum mengirim pengajuan. |
| FR-AUTH-004 | Officer harus login untuk mengakses fungsi lapangan. |
| FR-AUTH-005 | Akun officer dibuat oleh admin, bukan self-register. |
| FR-AUTH-006 | Backend memverifikasi JWT dan role pada endpoint protected. |

## Cemetery & Digital Twin

| ID | Requirement |
|---|---|
| FR-DT-001 | Sistem mendukung banyak cemetery. |
| FR-DT-002 | Cemetery memiliki zone. |
| FR-DT-003 | Zone memiliki block. |
| FR-DT-004 | Block memiliki plot. |
| FR-DT-005 | Plot dapat memiliki satu grave aktif pada MVP. |
| FR-DT-006 | Plot memiliki status Available, Reserved, Occupied, Restricted, atau Inactive. |
| FR-DT-007 | Setiap plot menyimpan version dan updated_at. |

## Search

| ID | Requirement |
|---|---|
| FR-SRCH-001 | Pengguna dapat mencari berdasarkan nama almarhum. |
| FR-SRCH-002 | Pencarian nama mendukung partial matching. |
| FR-SRCH-003 | Pengguna dapat mencari berdasarkan nomor plot. |
| FR-SRCH-004 | Pengguna dapat memfilter berdasarkan block dan cemetery. |
| FR-SRCH-005 | Hasil hanya menampilkan data yang diizinkan untuk publik. |

## Navigation

| ID | Requirement |
|---|---|
| FR-NAV-001 | Aplikasi dapat membaca lokasi perangkat saat izin diberikan. |
| FR-NAV-002 | Pengguna dapat membuka Google Maps untuk navigasi eksternal. |
| FR-NAV-003 | Aplikasi dapat menghitung jarak ke cemetery menggunakan Haversine. |
| FR-NAV-004 | Navigasi internal menggunakan graph jalur pejalan kaki. |
| FR-NAV-005 | Aplikasi menggunakan Dijkstra untuk mencari rute terpendek. |
| FR-NAV-006 | UI menampilkan bahwa lokasi plot merupakan perkiraan. |

## Availability

| ID | Requirement |
|---|---|
| FR-AVL-001 | Pengguna dapat melihat jumlah plot per status pada block. |
| FR-AVL-002 | Pengguna dapat melihat status plot individual. |
| FR-AVL-003 | Jumlah available tidak dihitung dari total minus occupied saja. |

## Application & Reservation

| ID | Requirement |
|---|---|
| FR-APP-001 | Pengguna memilih cemetery dan block untuk pengajuan. |
| FR-APP-002 | Pengguna tidak memilih plot spesifik. |
| FR-APP-003 | Backend memilih plot Available saat submit. |
| FR-APP-004 | Pemilihan dan reservasi plot dilakukan dalam transaksi database yang sama. |
| FR-APP-005 | Jika tidak ada plot Available, submit gagal dengan business error. |
| FR-APP-006 | Status pengajuan: Draft, Submitted, Under Review, Need Revision, Approved, Rejected. |
| FR-APP-007 | Rejected mengembalikan reserved plot menjadi Available. |
| FR-APP-008 | Approved tidak langsung mengubah plot menjadi Occupied. |
| FR-APP-009 | Plot menjadi Occupied setelah dikonfirmasi petugas. |
| FR-APP-010 | Draft dapat disimpan offline, tetapi submit harus online. |

## Officer Update

| ID | Requirement |
|---|---|
| FR-OFF-001 | Officer dapat mengubah status plot sesuai permission. |
| FR-OFF-002 | Officer dapat menambah/memperbarui data grave. |
| FR-OFF-003 | Foto wajib untuk perubahan yang dikategorikan memerlukan bukti. |
| FR-OFF-004 | Perubahan disimpan terlebih dahulu secara lokal. |
| FR-OFF-005 | UI menampilkan Pending Sync untuk operasi lokal. |
| FR-OFF-006 | Operasi disinkronkan saat koneksi tersedia. |

## Sync & Conflict

| ID | Requirement |
|---|---|
| FR-SYNC-001 | Setiap operasi memiliki operation_id unik. |
| FR-SYNC-002 | Server memproses operation_id secara idempotent. |
| FR-SYNC-003 | Setiap update mengirim base_version. |
| FR-SYNC-004 | Version mismatch menghasilkan HTTP 409. |
| FR-SYNC-005 | Client tidak melakukan auto-retry untuk validation error atau version conflict. |
| FR-SYNC-006 | Network error menggunakan exponential backoff. |

## File

| ID | Requirement |
|---|---|
| FR-FILE-001 | Foto dikompresi sebelum upload. |
| FR-FILE-002 | File disimpan pada object storage. |
| FR-FILE-003 | Database hanya menyimpan metadata dan object key/URL. |

## Audit

| ID | Requirement |
|---|---|
| FR-AUD-001 | Perubahan status plot dicatat. |
| FR-AUD-002 | Perubahan status application dicatat. |
| FR-AUD-003 | Audit log menyimpan actor, action, entity, timestamp, dan ringkasan perubahan. |
