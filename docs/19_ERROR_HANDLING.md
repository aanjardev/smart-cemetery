# Error Handling

## API Error Codes

| HTTP | Code | Meaning |
|---|---|---|
| 400 | VALIDATION_ERROR | input tidak valid |
| 401 | UNAUTHENTICATED | token tidak ada/invalid |
| 403 | FORBIDDEN | tidak memiliki permission |
| 404 | NOT_FOUND | entity tidak ditemukan |
| 409 | VERSION_CONFLICT | optimistic concurrency conflict |
| 409 | PLOT_NOT_AVAILABLE | tidak ada plot available |
| 409 | OPERATION_ALREADY_PROCESSED | operation sudah diproses; biasanya server mengembalikan result lama |
| 413 | FILE_TOO_LARGE | file melebihi limit |
| 422 | INVALID_STATE_TRANSITION | perubahan status tidak diperbolehkan |
| 500 | INTERNAL_ERROR | unexpected failure |
| 503 | TEMPORARILY_UNAVAILABLE | dependency/network sementara bermasalah |

## Mobile UX

### Network Failure

Tampilkan:

```text
Tidak dapat terhubung ke server.
Perubahan disimpan dan akan dicoba lagi.
```

khusus operation yang aman untuk offline.

### Reservation Failure

```text
Petak pada blok ini baru saja habis. Silakan pilih blok lain.
```

### Conflict

```text
Data petak telah berubah di server.
Muat data terbaru sebelum melanjutkan.
```

### Authentication Expired

Refresh token jika didukung. Jika gagal, arahkan login.

## Logging

Backend log harus memiliki:

- request_id;
- actor_id jika ada;
- route;
- error code;
- stack hanya pada server log;
- jangan log raw NIK/document.
