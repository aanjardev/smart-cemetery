# Mobile Android

Panduan setup: [README utama](../../README.md).
Setup session/Supabase lokal dan batas verifikasi: [Auth lokal](../../docs/LOCAL_AUTH.md).
Menu Akun sudah tersedia pada kode; APK terakhir masih tahap A sebelum Auth.
Rancangan screen/offline: [docs/11_MOBILE_APP_SPEC.md](../../docs/11_MOBILE_APP_SPEC.md).

Alur publik: daftar TPU → detail/ketersediaan/petak, atau pencarian → detail makam.
Cari `Siti` setelah migration dan seed pada backend selesai. Filter pencarian:
TPU, blok yang mengikuti TPU, nama, dan nomor petak; pagination 20 hasil.
Ada loading, hasil kosong, retry, dan perlindungan terhadap respons lama.
Koordinat demo sintetis. Detail TPU/makam menyediakan rute internal Dijkstra
menuju akses blok dengan titik awal manual; jarak Haversine ditampilkan terpisah.
Google Maps eksternal memakai Android intent dengan fallback browser, tanpa
dependency Flutter baru atau API key. Konfirmasi simulasi mencegah koordinat
demo disalahartikan sebagai lokasi kampus.
Skema jalur di dalam aplikasi memakai Flutter CustomPainter dan InteractiveViewer,
tanpa basemap Google. Rute biru diberi nomor yang sama dengan daftar langkah.
Graph dan detail TPU disimpan bersama melalui SharedPreferences privat Android;
write memakai commit atomik platform. Cache dipisahkan per API_BASE_URL dan TPU.
Menu **Navigasi tersimpan** di beranda bekerja setelah restart. Saat koneksi/503
gagal, snapshot valid terakhir dipakai dengan label offline dan waktu pembaruan;
404/invalid response tidak diganti dengan cache. Data rusak diabaikan.
Jika write gagal, layar memberi tahu rute belum tersimpan. Pencarian dan status
petak tidak ikut cache. **Perbarui jalur** mencoba server lagi.
Google Maps SDK, GPS, login, pengajuan, SQLite, dan sinkronisasi belum dibuat.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

`10.0.2.2` mengarah ke host pada Android Emulator. Device fisik perlu IP LAN host.
HTTP hanya untuk debug; release memakai URL HTTPS.
