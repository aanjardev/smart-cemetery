# Offline-First & Synchronization

## Scope

Offline-first terutama berlaku untuk officer.

Public user hanya mendapat best-effort cache.

## Write Flow

```mermaid
flowchart TD
    A[Officer edits data] --> B[Validate locally]
    B --> C[Write local entity state]
    C --> D[Create pending operation]
    D --> E{Backend reachable?}
    E -- No --> F[Keep Pending Sync]
    F --> G[Schedule retry]
    G --> E
    E -- Yes --> H[Send operationId + baseVersion]
    H --> I{Server result}
    I -- Success --> J[Mark Synced + update version]
    I -- 409 --> K[Mark Conflict]
    I -- 4xx validation --> L[Mark Needs Attention]
    I -- network/5xx --> G
```

## Pending Operation Schema

```text
operation_id uuid
entity_type text
entity_id uuid
action text
base_version integer
payload_json text
created_at datetime
retry_count integer
next_retry_at datetime
status enum(PENDING, SYNCING, SYNCED, CONFLICT, FAILED)
last_error_code text nullable
```

## Idempotency

`operation_id` dibuat mobile satu kali.

Jika mobile tidak menerima response dan mengirim ulang operation yang sama:

- server melihat operation_id sudah processed;
- server mengembalikan hasil yang sama;
- server tidak membuat mutation kedua.

## Exponential Backoff

Contoh:

```text
2s → 4s → 8s → 16s → 32s → max 60s
```

Tambahkan random jitter kecil.

## Retry Policy

### Auto Retry

- timeout;
- DNS/network error;
- HTTP 502/503/504;
- temporary server error.

### Jangan Auto Retry

- 400 validation error;
- 401 jika token harus refresh/login;
- 403 permission;
- 409 version conflict;
- 413 file too large.

## Optimistic Concurrency

Setiap plot memiliki version.

Update menggunakan:

```text
WHERE id = :id AND version = :baseVersion
```

Jika affected row = 0, return 409.

## Conflict UX

Mobile menampilkan:

- data versi lokal;
- data terbaru dari server;
- pilihan reload server state;
- perubahan harus diulang manual bila masih diperlukan.

Tidak ada silent merge untuk MVP.
