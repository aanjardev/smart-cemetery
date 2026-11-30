# Indeks Dokumentasi Smart Cemetery

Dokumen ini adalah pintu masuk seluruh dokumentasi implementasi.

## Implementasi lokal

- [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) — tahapan, kontrak, keputusan workflow, dan penerimaan.
- [SETUP_STATUS.md](SETUP_STATUS.md) — status setup dan hasil verifikasi mesin.
- [README proyek](../README.md) — perintah menjalankan backend, database, dan Android.

## Product & Scope

- [01_PRODUCT_SCOPE.md](01_PRODUCT_SCOPE.md) — scope, batasan, asumsi, target MVP.
- [02_PRD.md](02_PRD.md) — product requirements, persona, user story, acceptance criteria.
- [03_FUNCTIONAL_REQUIREMENTS.md](03_FUNCTIONAL_REQUIREMENTS.md) — kebutuhan fungsional bernomor.
- [04_NON_FUNCTIONAL_REQUIREMENTS.md](04_NON_FUNCTIONAL_REQUIREMENTS.md) — performa, keamanan, offline, baterai, reliability.
- [05_ROLES_PERMISSIONS.md](05_ROLES_PERMISSIONS.md) — role dan hak akses.

## Architecture & Data

- [06_SYSTEM_ARCHITECTURE.md](06_SYSTEM_ARCHITECTURE.md) — arsitektur mobile, network, backend, database.
- [07_DOMAIN_MODEL.md](07_DOMAIN_MODEL.md) — model domain dan invariant.
- [08_DATABASE_SCHEMA.md](08_DATABASE_SCHEMA.md) — rancangan tabel, relasi, index, dan PostGIS.
- [09_API_SPECIFICATION.md](09_API_SPECIFICATION.md) — kontrak REST API.
- [10_AUTH_SECURITY.md](10_AUTH_SECURITY.md) — JWT, Supabase Auth, authorization, PII.

## Mobile & Core Logic

- [11_MOBILE_APP_SPEC.md](11_MOBILE_APP_SPEC.md) — screen, navigation, state, cache.
- [12_OFFLINE_SYNC.md](12_OFFLINE_SYNC.md) — queue, retry, idempotency, optimistic concurrency.
- [13_NAVIGATION_GIS.md](13_NAVIGATION_GIS.md) — navigasi eksternal, internal, GPS, Dijkstra.
- [14_RESERVATION_WORKFLOW.md](14_RESERVATION_WORKFLOW.md) — alur pengajuan dan reservasi petak.
- [15_SEARCH_AVAILABILITY.md](15_SEARCH_AVAILABILITY.md) — pencarian dan ketersediaan.
- [16_COMPUTING_ALGORITHMS.md](16_COMPUTING_ALGORITHMS.md) — proses computing dan algoritma.

## Supporting Services

- [17_FILE_STORAGE.md](17_FILE_STORAGE.md) — foto/dokumen dan object storage.
- [18_NOTIFICATION.md](18_NOTIFICATION.md) — strategi notifikasi.
- [19_ERROR_HANDLING.md](19_ERROR_HANDLING.md) — error model dan UX failure state.

## Engineering

- [20_TESTING_STRATEGY.md](20_TESTING_STRATEGY.md) — unit, integration, mobile, sync, demo test.
- [21_SEED_DEMO_DATA.md](21_SEED_DEMO_DATA.md) — rancangan data dummy kampus.
- [22_DEPLOYMENT.md](22_DEPLOYMENT.md) — environment dan deployment.
- [23_PROJECT_STRUCTURE.md](23_PROJECT_STRUCTURE.md) — struktur repository.
- [24_CODING_CONVENTIONS.md](24_CODING_CONVENTIONS.md) — konvensi implementasi.
- [25_ROADMAP.md](25_ROADMAP.md) — tahapan implementasi.
- [26_DEMO_SCENARIO.md](26_DEMO_SCENARIO.md) — skenario demo end-to-end.
- [27_IMPLEMENTATION_CHECKLIST.md](27_IMPLEMENTATION_CHECKLIST.md) — checklist pengerjaan.
- [28_GIT_WORKFLOW.md](28_GIT_WORKFLOW.md) — branching, commit, PR.
- [DECISION_LOG.md](DECISION_LOG.md) — ringkasan keputusan yang sudah dikunci.

## Architecture Decision Records

Lihat folder [`adr/`](adr/):

- ADR-001 — multi-TPU architecture dengan single demo site.
- ADR-002 — PostgreSQL + PostGIS.
- ADR-003 — Supabase Auth/JWT dengan backend verification.
- ADR-004 — offline-first untuk petugas.
- ADR-005 — server-side automatic plot allocation.
- ADR-006 — navigasi internal berbasis graph + Dijkstra.
