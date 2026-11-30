# Notification Strategy

## MVP Priority

Notifikasi bukan dependency untuk source of truth.

Aplikasi selalu membaca status terbaru melalui API ketika dibuka/refreshed.

## Event MVP

Jika FCM diimplementasikan:

- application approved;
- application rejected;
- application needs revision.

## Deferred

- ziarah reminder;
- operational broadcast;
- officer task assignment;
- marketing notification.

## Data Model

Simpan device token terpisah:

```text
device_tokens
- id
- user_id
- token
- platform
- last_seen_at
- is_active
```

## Failure Principle

Gagal mengirim push tidak boleh rollback perubahan application.

Push adalah side effect setelah transaksi utama sukses.
