# ADR-005: Server-Side Automatic Plot Allocation

## Status

Accepted.

## Context

User tidak memilih plot spesifik; user memilih cemetery dan block.

## Decision

Saat application submit, server memilih satu plot Available dan langsung membuat reservation dalam satu database transaction.

## Allocation MVP

`plot_number ASC`.

## Consequences

Positive:

- mencegah race condition;
- mobile lebih sederhana;
- aturan alokasi dapat diubah di server.

Negative:

- user tidak memiliki kebebasan memilih petak tertentu pada MVP.
