# ADR-002: PostgreSQL + PostGIS

## Status

Accepted.

## Context

Sistem memiliki data administratif dan spasial.

## Decision

Gunakan PostgreSQL sebagai relational source of truth dan PostGIS untuk geometry/geography.

## Reasons

- transaction kuat;
- constraint relational;
- spatial index;
- mendukung search extension;
- sesuai reservation concurrency requirement.

## Consequences

Tim perlu memahami migration, SQL, dan tipe PostGIS.
