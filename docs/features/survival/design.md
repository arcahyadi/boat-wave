# Survival

**Status:** implemented · **Updated:** 2026-12-29 · [GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Konsumsi BBM mengikuti gas. Lapar, haus, stamina dan suhu memberi alasan untuk menjaga bekal. Hujan membantu mengumpulkan air namun juga mengisi lambung. Perbaiki kerusakan, kuras air atau pasang pompa. [ASSUMPTION] Bila penuh, pulih di posisi yang sama dengan pengurangan 3% saldo dan paling banyak satu part lepas. Creative bebas penalti.

### Peringatan di laut

[ASSUMPTION] Saat tingkat kenyang atau hidrasi turun di bawah 40%, angkanya muncul di atas panel kecepatan. Indikator stamina muncul di bawah 24%. Suhu tubuh terlihat selama kapal berada di Laut Kutub tanpa pemanas atau suhu masih di bawah 35 °C. Di Creative, baris ini tersembunyi.

Perisai retak menandai setiap kondisi yang sedang merusak lambung. Makanan atau minuman yang mencapai nol dan suhu di bawah ambang kerusakan dapat memunculkan tanda ini bersamaan. Selama perlindungan setelah pemulihan, angka kebutuhan tetap terlihat tanpa perisai retak. Jika ruang terlalu pendek, baris kebutuhan mengalah pada peringatan bahaya dan aksi seperti menarik pancing atau mengambil barang.

Saat mesin mogok, HUD membedakan mesin rusak dan BBM habis. Jika air masuk melebihi 25%, HUD juga menampilkan persentasenya selama kedua pesan muat. Layar sempit mengutamakan penyebab mesin mogok.

[ASSUMPTION] Di Laut Kutub tanpa pemanas, peringatan dini muncul saat suhu tubuh turun di bawah 35 °C. Di bawah 34 °C, dingin mulai merusak kapal. Kerusakan berlanjut sampai suhu pulih, termasuk saat pemanas baru dipasang.

Ketuk peringatan suhu untuk membuka Bengkel selama kapal masih di Laut Kutub tanpa pemanas. Setelah pemanas terpasang atau kapal keluar dari wilayah itu, anjuran memasang pemanas hilang. Jika suhu masih berbahaya, ketuk peringatan kerusakan untuk memeriksa suhu di Persediaan.

HUD membedakan lapar, haus dan kelelahan. Jika makanan dan minuman sama-sama di bawah 24%, HUD mendahulukan kebutuhan yang nilainya lebih rendah. Peringatan stamina muncul di bawah 15%. Creative bebas dari peringatan Survival.

### Persediaan dan mesin

- Saat kapal kering, Kuras air tidak aktif dan tidak menghabiskan stamina. Jika masih ada air, Persediaan menampilkan setidaknya 1%.
- Saat indikator BBM menunjukkan 100%, drum tetap di laut. Pemain bisa mengambil barang lain di dekatnya lebih dulu. Drum bisa diambil saat indikator turun.
- BBM habis atau mesin rusak total mematikan mesin dan [autopilot](../navigation/design.md#aturan-bermain). Setelah mengisi BBM atau memperbaiki mesin, pemain bisa menyalakan kembali mesin atau autopilot.

## History

- 2026-12-29 — D-012 menambahkan indikator kebutuhan dan tanda kerusakan di HUD.
- 2026-12-29 — Lindungi stamina dan drum BBM saat tindakan belum diperlukan. Autopilot berhenti saat mesin mogok.

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
