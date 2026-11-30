# Roles & Permissions

## Roles

- `public` — pengguna tanpa session.
- `user` — masyarakat terautentikasi.
- `officer` — petugas lapangan.
- `admin` — pengelola.

## Permission Matrix

| Action | Public | User | Officer | Admin |
|---|---:|---:|---:|---:|
| Lihat cemetery | ✓ | ✓ | ✓ | ✓ |
| Search grave | ✓ | ✓ | ✓ | ✓ |
| Lihat detail grave publik | ✓ | ✓ | ✓ | ✓ |
| Lihat availability | ✓ | ✓ | ✓ | ✓ |
| Navigasi | ✓ | ✓ | ✓ | ✓ |
| Buat draft application |  | ✓ |  | ✓ |
| Submit application |  | ✓ |  | ✓ |
| Lihat application sendiri |  | ✓ |  | ✓ |
| Update plot |  |  | ✓ | ✓ |
| Update grave |  |  | ✓ | ✓ |
| Upload officer evidence |  |  | ✓ | ✓ |
| Review application |  |  |  | ✓ |
| Kelola officer account |  |  |  | ✓ |
| Lihat audit log penuh |  |  |  | ✓ |

## Authorization Rules

- `user` hanya boleh membaca application yang dimilikinya.
- `officer` hanya boleh memperbarui cemetery yang ditugaskan kepadanya.
- `admin` dapat memiliki scope satu atau beberapa cemetery.
- backend tidak boleh menerima `role` dari request body sebagai sumber kebenaran.
- role dibaca dari server-side profile/claims.
