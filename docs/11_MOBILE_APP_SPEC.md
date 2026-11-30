# Mobile App Specification

## Platform

- Flutter
- Android
- portrait-first untuk MVP

## Navigation Structure

```text
Splash
├── Home
│   ├── Search
│   │   └── Search Result
│   │       └── Grave Detail
│   ├── Cemetery Detail
│   │   ├── Digital Twin
│   │   │   ├── Block Detail
│   │   │   └── Internal Navigation
│   │   └── Availability
│   └── Application
│       ├── Draft
│       ├── Review
│       └── Status
├── Login / Register
└── Officer Mode
    ├── Assigned Cemetery
    ├── Plot Detail
    ├── Edit Plot
    ├── Capture Evidence
    └── Sync Queue
```

## Core Screens

### Home

- search box;
- shortcut cemetery;
- nearest demo site;
- availability summary.

### Search

Input:

- deceased name;
- cemetery;
- block;
- plot number.

### Grave Detail

Tampilkan:

- deceased name;
- cemetery;
- block;
- plot;
- burial date;
- map;
- external navigation;
- internal navigation.

### Digital Twin

Menampilkan block dan plot.

Status menggunakan warna konsisten, tetapi selalu sertakan label/legend agar tidak bergantung pada warna.

### Application

User memilih:

- cemetery;
- block.

User tidak memilih plot.

### Officer Plot Detail

Tampilkan:

- current status;
- version;
- pending local state bila ada;
- evidence;
- action yang diperbolehkan.

### Sync Queue

Untuk setiap operation:

- entity;
- created time;
- retry count;
- status;
- last error;
- action retry/manual review jika dibutuhkan.

## Local State

Disarankan:

- Riverpod atau Bloc;
- satu state management dipilih dan dipakai konsisten.

## Local Database

SQLite table minimal:

- cached_cemeteries
- cached_zones
- cached_blocks
- cached_plots
- cached_graves
- cached_nav_nodes
- cached_nav_edges
- pending_operations
- pending_uploads
- application_drafts

## Connectivity

Jangan menganggap `network available` berarti server reachable.

Sync dilakukan berdasarkan hasil request ke backend, bukan hanya status Wi-Fi/mobile data.
