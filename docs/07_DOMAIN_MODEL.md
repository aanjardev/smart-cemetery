# Domain Model

## Hierarchy

```text
Cemetery
└── Zone
    └── Block
        └── Plot
            └── Grave
```

## Cemetery

Mewakili satu TPU.

Field penting:

- id
- name
- address
- latitude
- longitude
- area_geometry
- service_hours
- is_active

## Zone

Subdivision cemetery.

- id
- cemetery_id
- name
- geometry

## Block

Unit operasional yang berisi plot.

- id
- zone_id
- code
- name
- geometry
- is_active

## Plot

Unit lahan individual.

Status:

- `AVAILABLE`
- `RESERVED`
- `OCCUPIED`
- `RESTRICTED`
- `INACTIVE`

Field kritis:

- id
- block_id
- plot_number
- point
- status
- version
- updated_at

## Grave

Data makam aktif.

- id
- plot_id
- deceased_name
- burial_date
- public_note
- visibility
- is_active

## Application

Permohonan penggunaan lahan.

Status:

- `DRAFT`
- `SUBMITTED`
- `UNDER_REVIEW`
- `NEED_REVISION`
- `APPROVED`
- `REJECTED`

## Reservation

Relasi sementara antara application dan plot.

Reservation aktif ada sejak submit sukses sampai:

- application rejected/cancelled → plot available;
- kejadian pemakaman dikonfirmasi → plot occupied.

## Invariants

1. satu plot maksimal satu active reservation;
2. plot reserved harus memiliki active reservation;
3. plot occupied harus memiliki active grave;
4. reservation hanya dibuat server;
5. plot version meningkat setiap accepted mutation;
6. operation ID diproses maksimal satu kali secara efektif;
7. application tidak boleh approved jika reservation hilang;
8. public response tidak menyertakan PII pemohon.
