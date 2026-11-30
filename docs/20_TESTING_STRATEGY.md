# Testing Strategy

## Test Pyramid

### Unit Test

Backend:

- reservation allocation;
- state transition;
- permission;
- validation;
- version conflict;
- retry classification.

Mobile:

- Haversine;
- Dijkstra;
- validation;
- queue state;
- backoff calculator.

## Integration Test

Gunakan test database.

Wajib:

1. submit application mengalokasikan plot;
2. dua concurrent submit untuk satu remaining plot → hanya satu sukses;
3. reject → plot kembali available;
4. duplicate operation ID tidak menghasilkan double update;
5. stale version → 409;
6. unauthorized officer → 403;
7. public endpoint tidak mengeluarkan PII.

## Mobile Integration

- cache load;
- create pending operation;
- restart app tidak menghilangkan queue;
- reconnect menjalankan sync;
- conflict muncul sebagai state yang dapat dilihat user.

## Navigation Test

Graph kecil dengan expected shortest path.

Contoh:

```text
A-B 5
A-C 10
B-C 2

A → C harus A-B-C dengan total 7.
```

## Demo Acceptance Test

Ikuti `26_DEMO_SCENARIO.md`.

## Manual Network Simulation

Uji:

- airplane mode;
- Wi-Fi putus;
- latency throttling;
- request timeout;
- backend dimatikan;
- reconnect.

## File Test

- foto valid;
- file terlalu besar;
- unsupported MIME;
- upload retry.
