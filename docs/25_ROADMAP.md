# Implementation Roadmap

## Phase 0 — Project Bootstrap

- repository;
- Flutter app;
- Express API;
- PostgreSQL/PostGIS;
- environment configuration;
- linting;
- basic CI optional.

## Phase 1 — Core Data

- migration cemetery/zone/block/plot/grave;
- seed demo;
- GET cemetery;
- availability;
- search grave.

**Milestone:** public user dapat browse dan search.

## Phase 2 — Map & Navigation

- Google Maps SDK;
- plot marker/block visualization;
- Haversine;
- external Maps intent;
- navigation graph;
- Dijkstra.

**Milestone:** user dapat menuju demo site dan mengikuti rute internal.

## Phase 3 — Authentication

- Supabase Auth;
- backend JWT verification;
- user profile;
- role;
- officer assignment.

**Milestone:** user dan officer memiliki protected flow.

## Phase 4 — Application & Reservation

- application draft;
- document upload;
- submit transaction;
- automatic plot allocation;
- application status.

**Milestone:** end-to-end application berhasil.

## Phase 5 — Officer Mode

- cached snapshot;
- edit plot;
- evidence photo;
- local SQLite mutation.

**Milestone:** officer dapat bekerja offline.

## Phase 6 — Sync

- operation queue;
- idempotency;
- exponential backoff;
- optimistic concurrency;
- conflict UI.

**Milestone:** reconnect menghasilkan sinkronisasi aman.

## Phase 7 — Hardening & Demo

- test;
- error state;
- loading state;
- demo reset;
- staging deployment;
- scripted demo.

## Deferred

- custom admin dashboard;
- advanced notification;
- Saved Graves;
- reporting;
- analytics;
- iOS.
