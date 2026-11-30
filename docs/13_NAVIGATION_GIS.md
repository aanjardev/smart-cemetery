# Navigation & GIS

## 1. Navigasi Eksternal

**Navigasi eksternal** berarti perjalanan dari posisi pengguna saat ini menuju pintu masuk/lokasi umum TPU.

Untuk MVP, aplikasi tidak perlu membuat turn-by-turn navigation sendiri.

Aplikasi menyediakan tombol:

```text
Buka di Google Maps
```

Tombol membuka aplikasi Google Maps melalui URI/deep link menggunakan latitude-longitude cemetery.

Contoh konsep:

```text
google.navigation:q=-7.123,112.456
```

Jika Google Maps tidak tersedia, aplikasi dapat membuka browser map URL.

## 2. Navigasi Internal

Navigasi internal dimulai setelah pengguna berada di lokasi cemetery.

Tujuan:

- block;
- akses plot;
- perkiraan posisi plot.

Algoritma:

- graph manual;
- Dijkstra;
- edge weight = distance meter.

## 3. Graph

### Node

Contoh node:

- entrance;
- intersection;
- block access;
- plot access.

### Edge

Merepresentasikan jalur yang dapat dilalui.

```text
A --12m-- B --8m-- C
            |
           6m
            |
            D
```

## 4. Dijkstra

Mobile dapat mengunduh graph cemetery dan menyimpannya secara lokal.

Input:

- start node terdekat dari lokasi user;
- target node yang terhubung dengan block/plot.

Output:

- ordered node list;
- total path distance.

## 5. Haversine

Haversine digunakan untuk jarak geografis langsung:

- user → cemetery;
- memilih cemetery terdekat.

Haversine **bukan** panjang rute internal.

## 6. GPS Accuracy

UI wajib menampilkan informasi bahwa lokasi plot merupakan perkiraan.

Target MVP:

- mengantar ke block dan area plot;
- bukan ke batu nisan secara presisi.

## 7. Demo Campus Mode

Lokasi kampus dipakai sebagai simulated cemetery:

- satu area = cemetery;
- beberapa sub-area = zone/block;
- titik dummy = plot;
- jalur pedestrian kampus = navigation edges.

Data tetap memakai domain cemetery agar implementasi bisa dipindahkan ke TPU asli.
