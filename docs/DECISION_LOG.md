# Decision Log

Keputusan yang telah dikunci untuk MVP:

1. Target: MVP yang bisa didemokan.
2. Demo: satu simulated cemetery site menggunakan data dummy yang dapat diuji di kampus.
3. Architecture: tetap multi-TPU.
4. Platform: Android.
5. Mobile: Flutter.
6. Backend: Node.js + Express.
7. Database: PostgreSQL + PostGIS.
8. Maps: Google Maps.
9. Roles: public/user, officer, admin.
10. Public basic access: tanpa login.
11. Application submit: login wajib.
12. Officer: login wajib.
13. Custom admin dashboard: deferred.
14. Public account: self-register.
15. Officer account: dibuat admin.
16. Admin account: seed/manual secure process.
17. Auth: JWT; Supabase Auth direkomendasikan.
18. Login: email + password.
19. Hierarchy: Cemetery → Zone → Block → Plot → Grave.
20. Plot statuses: Available, Reserved, Occupied, Restricted, Inactive.
21. One active grave per plot pada MVP.
22. Search: name + plot number + block + cemetery.
23. Public grave fields dibatasi; applicant PII private.
24. External navigation: buka Google Maps.
25. Internal navigation: Dijkstra.
26. Internal graph: dibuat manual untuk demo.
27. GPS: sampai block/perkiraan plot.
28. Public dapat melihat plot individual.
29. User memilih cemetery + block; bukan plot.
30. Submit sukses langsung membuat reservation.
31. Concurrency: request transaction yang berhasil lebih dulu mendapat plot.
32. Keputusan lanjutan mengikuti rekomendasi package dokumentasi ini.
