# ADR-001: Multi-TPU Architecture dengan Single Demo Site

## Status

Accepted.

## Context

MVP hanya menggunakan satu lokasi dummy di kampus, tetapi konsep produk ditujukan untuk banyak TPU.

## Decision

Semua entity hierarkis tetap memiliki relasi yang memungkinkan multi-cemetery.

Tidak ada hard-coded cemetery ID pada domain logic.

## Consequences

Positive:

- demo sederhana;
- arsitektur tidak perlu dirombak saat menambah TPU.

Negative:

- schema sedikit lebih kompleks dibanding prototype single-site.
