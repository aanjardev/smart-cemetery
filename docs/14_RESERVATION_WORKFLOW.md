# Application & Reservation Workflow

## Keputusan Produk

User **tidak memilih petak**.

User hanya memilih:

- cemetery;
- block.

Server mengalokasikan plot available saat submit.

## Mengapa Server yang Memilih?

- menghindari race condition;
- menghindari user memilih plot yang baru saja diambil orang lain;
- memudahkan aturan alokasi diubah;
- source of truth tetap di server.

## Submit Transaction

Pseudo SQL:

```sql
BEGIN;

SELECT id
FROM plots
WHERE block_id = :block_id
  AND status = 'AVAILABLE'
ORDER BY plot_number
FOR UPDATE SKIP LOCKED
LIMIT 1;

-- jika tidak ada row -> rollback + PLOT_NOT_AVAILABLE

UPDATE plots
SET status = 'RESERVED',
    version = version + 1,
    updated_at = NOW()
WHERE id = :plot_id;

INSERT INTO reservations (...);

UPDATE applications
SET status = 'SUBMITTED',
    submitted_at = NOW()
WHERE id = :application_id;

COMMIT;
```

## Allocation Rule MVP

Gunakan deterministic ordering:

```text
plot_number ASC
```

Nanti aturan dapat diganti tanpa mengubah mobile.

## State Transition

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> SUBMITTED
    SUBMITTED --> UNDER_REVIEW
    UNDER_REVIEW --> NEED_REVISION
    NEED_REVISION --> SUBMITTED
    UNDER_REVIEW --> APPROVED
    UNDER_REVIEW --> REJECTED
```

## Plot State Relation

### Submit Success

```text
AVAILABLE → RESERVED
```

### Application Rejected

```text
RESERVED → AVAILABLE
reservation active → released
```

### Application Approved

Plot tetap:

```text
RESERVED
```

### Burial Confirmed by Officer

```text
RESERVED → OCCUPIED
reservation active → completed
grave record → active
```

## Offline Rule

- draft: boleh lokal;
- submit: wajib online;
- UI harus menjelaskan bahwa draft tidak mengunci petak.
