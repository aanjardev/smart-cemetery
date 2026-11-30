# Seed & Demo Data

## Tujuan

Demo tidak menggunakan makam nyata.

Data dirancang untuk diuji di kampus sambil mempertahankan domain Smart Cemetery.

## Dataset Minimum

### Cemetery

```text
Demo Cemetery Campus
```

Satu lokasi kampus dipetakan sebagai cemetery dummy.

### Zone

Minimal 2:

- Zone A
- Zone B

### Block

Minimal 4:

- A1
- A2
- B1
- B2

### Plot

20–40 plot.

Campuran status:

- Available;
- Reserved;
- Occupied;
- Restricted;
- Inactive.

### Grave

10–15 grave dummy.

Gunakan nama fiktif yang jelas, misalnya:

- Ahmad Contoh
- Siti Demo
- Budi Simulasi

Jangan memakai data orang sungguhan tanpa izin.

### Users

- 1 public user account;
- 1 officer;
- 1 admin.

### Application

Seed:

- one Draft;
- one Under Review;
- one Approved;
- one Rejected.

## Navigation Graph

Gunakan jalur pedestrian kampus yang aman untuk demo.

Node minimal:

- entrance;
- 2–4 intersection;
- 4 block access.

## Reset

Sediakan development seed reset.

Contoh:

```bash
npm run db:reset
npm run db:seed
```

Perintah final menyesuaikan migration tool yang dipilih.
