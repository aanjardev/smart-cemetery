# ADR-004: Offline-First untuk Officer

## Status

Accepted.

## Context

Jaringan pada lokasi lapangan dapat tidak stabil.

## Decision

Officer mutation ditulis ke SQLite terlebih dahulu, lalu dikirim melalui persistent sync queue.

## Required Safeguards

- operation ID;
- idempotency;
- base version;
- retry policy;
- visible sync status.

## Consequences

Mobile menjadi lebih kompleks, tetapi demo benar-benar menunjukkan mobile & wireless computing.
