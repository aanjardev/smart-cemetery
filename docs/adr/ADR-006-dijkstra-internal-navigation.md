# ADR-006: Graph Manual + Dijkstra untuk Navigasi Internal

## Status

Accepted.

## Context

GPS tidak cukup presisi untuk menentukan jalur internal dan external map tidak selalu memiliki struktur jalur TPU.

## Decision

Gunakan graph jalur manual per cemetery.

Dijkstra dijalankan pada mobile untuk shortest path.

## Consequences

- graph harus dibuat untuk setiap demo/TPU;
- navigasi dapat berjalan dari cache;
- rute mengikuti jalur yang memang dimodelkan.
