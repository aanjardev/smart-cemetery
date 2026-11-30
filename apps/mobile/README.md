# Mobile Android

Panduan setup: [README utama](../../README.md).
Rancangan screen/offline: [docs/11_MOBILE_APP_SPEC.md](../../docs/11_MOBILE_APP_SPEC.md).

Bootstrap menyediakan layar awal dan pemeriksaan `/ready`.
Pencarian, peta, login, pengajuan, SQLite, dan sinkronisasi belum dibuat.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

`10.0.2.2` mengarah ke host pada Android Emulator. Device fisik perlu IP LAN host.
HTTP hanya untuk debug; release memakai URL HTTPS.
