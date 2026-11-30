# ADR-003: Supabase Auth + JWT Verification pada Backend

## Status

Accepted for MVP, replaceable.

## Context

Tim tidak ingin mengunci implementasi pada Firebase Authentication.

## Decision

Gunakan JWT sebagai mekanisme API authentication.

Supabase Auth direkomendasikan sebagai identity provider MVP.

Backend Node.js memverifikasi token dan mengambil role/permission dari trusted application data.

## Consequences

- mobile tidak menyimpan password application-side;
- backend tetap dapat diganti ke identity provider lain jika kontrak JWT dipertahankan;
- Supabase service role key hanya berada pada trusted server.
