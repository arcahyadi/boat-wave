# Boat Wave — Game Design Document

**Version:** 0.12 · **Updated:** 2026-12-29 · [Features](#feature-index) · [Decisions](#decisions) · [Change log](#change-log)

## Ringkasan

Pemain mengemudikan kapal kecil di lautan tanpa batas. Dari balik puncak ombak mungkin muncul batang kayu, punggung paus, atau siluet pulau yang sudah lama dicari. Pemain memilih kapan menerjang ombak, kapan mematikan mesin untuk memancing, dan kapan menghabiskan tabungan agar kapal sanggup berlayar lebih jauh.

| Aspek | Keputusan |
|---|---|
| Pengalaman | Eksplorasi 3D, simulasi kapal, single-player, endless. Seluruh permainan inti bisa dimainkan offline. |
| Pemain | Penggemar pelayaran santai yang sesekali ingin menguji kemampuan membaca ombak. |
| Platform | Android dan iOS dengan sentuhan. Windows, macOS dan Linux dengan keyboard, mouse dan pemetaan controller bawaan. |
| Kamera | Third-person dari belakang kapal. Zoom masuk sampai sudut pandang kemudi. |
| Engine | Godot 4 untuk prototipe. Lihat [rancangan teknis](TDD.md). |
| Arah | Semi-realistis sinematik. Pelayaran tenang terasa hangat, badai menonjolkan skala ombak dari dek kapal kecil. Lihat [panduan seni](ART_DIRECTION.md). |

## Prinsip desain

1. **Ombak adalah tantangan utama.** Arah datang dan bentuk puncaknya harus terbaca sebelum pemain memilih sudut dan kecepatan.
2. **Laut boleh sepi.** Sisakan waktu untuk menikmati suara mesin, memancing dan mengamati langit. Daratan harus terasa seperti penemuan besar.
3. **Pemain adalah kapal.** Semua aktivitas berlangsung dari kapal, termasuk berdagang dan mengambil persediaan di pulau. Tidak ada avatar berjalan.
4. **Horor hanya membangun suasana.** Radio aneh atau bayangan raksasa tidak mengubah kendali, merusak kapal, mengurangi sumber daya, atau memicu kematian. Badai fisik tetap berbahaya.
5. **Perjalanan milik pemain.** Misi opsional, tanpa akhir wajib. Pemain offline tetap bisa membuka semua peningkatan fungsional.

## Siklus bermain

**Baca laut → pilih arah dan kecepatan → temukan persediaan atau tangkap ikan → konsumsi, simpan, atau jual → tingkatkan kapal → berlayar lebih jauh.**

Kedua mode berbagi laut, fisika, cuaca, eksplorasi dan aktivitas memancing.

| Aspek | Creative | Survival |
|---|---|---|
| Tujuan | Bereksperimen dengan kapal dan kondisi laut | Menjaga kapal dan persediaan selama perjalanan |
| Batas | [ASSUMPTION] Kapal dan upgrade bebas, tanpa biaya konsumsi. Bisa mengatur waktu dan cuaca. | Bahan bakar, lambung, mesin, air masuk, lapar, haus, stamina dan suhu |
| Tenggelam | [ASSUMPTION] Tegakkan kembali kapal tanpa penalti | [Pulih di titik yang sama](features/boat/design.md) dengan sedikit kehilangan uang dan part |

## Layar dan progres

**Pelayaran baru** membuka pilihan mode dan slot. **Lanjutkan** menampilkan perjalanan tersimpan. Di laut, pemain dapat membuka **Pengaturan**, **Bengkel kapal** dan **Simpan**.

- **Ekonomi.** Saldo memakai USD ($) virtual. Jarak, peti, penjualan barang dan ikan, penemuan lokasi, foto satwa, badai yang dilalui dan pencapaian memberi peluang memperoleh uang. XP menaikkan level. Pemain juga bisa membeli kapal baru.
- **Upgrade.** Pasang part temuan atau bayar dengan saldo. Persediaan pulau terbatas. Mesin, baling-baling, kemudi, lambung, penstabil, tangki, penyimpanan, penerangan dan alat pancing memengaruhi kemampuan kapal. Pemain membuka radar dan autopilot melalui upgrade.
- **Memancing.** Perlambat kapal, lempar kail, tarik saat ikan menggigit. Catat spesies dan kelangkaan saat tertangkap, kemudian makan, simpan atau jual. Ada peluang mendapat hadiah tambahan. Contoh kelas koleksi meliputi Common, Rare dan Legendary.
- **Monetisasi.** Iklan berhadiah sangat jarang dan sukarela, khusus mobile. Pembelian opsional sebatas kosmetik atau percepatan progres. Tidak ada interupsi saat berlayar, statistik eksklusif berbayar atau kewajiban terhubung untuk bermain.

## Feature index

`implemented` menandai fitur yang dapat dimainkan pada prototipe. `changed — code pending` berarti rancangan sudah berubah dan prototipe masih memakai perilaku lama. `in progress` menandai fitur dengan bagian yang belum terhubung. Batas verifikasi perangkat ada di [roadmap](ROADMAP.md).

| Feature | Status | Scope | Summary | Docs |
|---|---|---|---|---|
| Laut | implemented | M1 | Gelombang tenang hingga ekstrem, buih, ombak raksasa langka | [design](features/ocean/design.md) |
| Kapal | implemented | M1 | Daya apung, mesin, kemudi, kamera dan pemulihan. Kaca lipat pada perahu awal | [design](features/boat/design.md) |
| Langit dan cuaca | implemented | M2 | Sehari 40 menit, fase bulan, cerah, berawan, hujan, kabut, petir, badai dan laut hening | [design](features/weather/design.md) |
| Perjalanan | implemented | M2 | Kayu, paus, peti, part, daratan sangat langka dan interaksi dari kapal | [design](features/exploration/design.md) |
| Menu dan save | implemented | M3 | Dua mode, beberapa slot, delapan bahasa dan penyimpanan lokal | [design](features/saves/design.md) |
| Memancing | implemented | M3 | Makanan, koleksi, kelangkaan, hadiah dan penjualan | [design](features/fishing/design.md) |
| Survival | implemented | M3 | Konsumsi, peringatan bahaya, suhu, perbaikan, tenggelam dan pemulihan | [design](features/survival/design.md) |
| Ekonomi dan armada | implemented | M3–M4 | XP, USD, upgrade dan pembelian kapal dari motorboat sampai yacht | [design](features/fleet/design.md) |
| Navigasi dan NPC | implemented | M4 | Radar sebagai minimap, autopilot, kapal NPC langka, barter atau jual beli dan misi opsional | [design](features/navigation/design.md) |
| Bioma dan misteri | implemented | M4 | Tropis, laut dalam, kutub, sabuk badai, laut berkabut, bioluminesensi dan perairan misterius | [design](features/biomes/design.md) |
| Suasana | implemented | M4 | Radio, instrumen, kaca lipat dan wiper, lampu, klakson, getaran, mesin, mode foto dan HUD tersembunyi | [design](features/atmosphere/design.md) |
| Monetisasi | in progress | M5 | Iklan berhadiah dan pembelian opsional dengan pengujian offline | [design](features/commerce/design.md) |

## Milestones

Prototipe 0.1.2 mencakup M1 sampai M4 dan [delapan bahasa offline](features/saves/design.md#bahasa). [Perbandingan visual](ROADMAP.md#prototipe-visual) mencakup laut, kapal, cuaca dan kamera. M5 berfokus pada pengalaman offline. Integrasi toko dan iklan ditunda.

## Decisions

| ID | Date | Decision | Alternatives considered | Why | Affects |
|---|---|---|---|---|---|
| D-001 | 2026-12-13 | Uji Godot 4 | Unity, Unreal | Pilihan awal pemilik proyek untuk lima platform | [TDD](TDD.md) |
| D-002 | 2026-12-13 | Laut procedural tanpa akhir, kendali hanya pada kapal | Peta tetap, karakter berjalan | Pelayaran dan kelangkaan daratan menjadi fokus | [Laut](features/ocean/design.md) |
| D-003 | 2026-12-13 | Respawn di posisi tenggelam | Muat ulang, permadeath | Pertahankan jarak tempuh sambil memberi konsekuensi ringan | [Kapal](features/boat/design.md) |
| D-004 | 2026-12-13 | Portrait bawaan mobile, landscape didukung | Landscape saja | Pilihan pengguna untuk dua cara memegang perangkat | [Komposisi](ART_DIRECTION.md#komposisi) |
| D-005 | 2026-12-13 | Horor atmosferis tanpa bahaya langsung | Makhluk menyerang | Pertahankan suasana santai | [Suara](ART_DIRECTION.md#suara) |
| D-006 | 2026-12-13 | Permainan inti offline, layanan toko opsional | Ketergantungan koneksi | Perjalanan tetap tersedia tanpa jaringan | [Data lokal](TDD.md#penyimpanan-dan-layanan) |
| D-007 | 2026-12-13 | Visual semi-realistis sinematik, hangat saat tenang. Storm Run hanya acuan visual | Gaya lukisan awal | Pemilik ingin kualitas cahaya, air dan bahan serupa. Bentuk kapal dan dunia mengikuti kebutuhan Boat Wave | [Panduan seni](ART_DIRECTION.md) · [Kapal](features/boat/design.md) |
| D-008 | 2026-12-13 | Kaca depan perahu awal bisa dilipat dan dinaikkan saat hujan | Tanpa kaca atau kaca pendek tetap | Pemilik ingin pandangan terbuka sekaligus perlindungan saat hujan | [Kaca depan](features/atmosphere/design.md#kaca-depan-perahu-awal) |
| D-009 | 2026-12-14 | Delapan bahasa offline, pilih otomatis atau manual di perangkat | Satu bahasa tetap atau pilihan per slot | Pemain bisa beralih bahasa tanpa memulai perjalanan baru | [Bahasa](features/saves/design.md#bahasa) |
| D-010 | 2026-12-29 | Kembali menjeda pelayaran di Android. Tombol radio di samping stik menampilkan stasiun aktif | Langsung keluar saat Kembali, radio hanya lewat menu | Pemain bisa membatalkan gestur yang tidak disengaja dan mengganti stasiun saat mengemudi | [Jeda](features/saves/design.md#aturan-bermain) · [Radio](features/atmosphere/design.md#radio-di-layar-sentuh) |
| D-011 | 2026-12-29 | HUD menyebut penyebab mesin mogok dan menampilkan air masuk di baris yang sama jika cukup ruang | Peringatan air menggantikan pesan mesin | Pemain perlu tahu apakah harus mencari BBM atau memperbaiki mesin | [Survival](features/survival/design.md#peringatan-di-laut) |
| D-012 | 2026-12-29 | Tampilkan kebutuhan saat menurun dan tandai tiap penyebab kerusakan dengan perisai retak | Empat pengukur permanen atau satu peringatan bergantian | Pemain bisa membaca beberapa bahaya sekaligus sambil tetap melihat ombak | [Survival](features/survival/design.md#peringatan-di-laut) |
| D-013 | 2026-12-29 | Kenali ketukan panel saat jari terangkat. Ketika ikan menyambar, baca ketukan saat jari menyentuh layar. | Jalankan semua aksi saat jari menyentuh layar | Pemain bisa menggeser kamera dari panel dan tetap menentukan waktu menarik kail secara tepat | [Kontrol sentuh](features/boat/design.md#kontrol-sentuh) |

## Hal yang masih terbuka

- Uji apakah kebutuhan Survival memberi alasan untuk memancing tanpa memotong waktu santai. Tentukan aturan Creative dan pemisahan koleksi antar-mode setelah uji itu.
- Harga, laju XP, peluang tangkapan, batas iklan, distribusi toko desktop dan daftar perangkat minimum belum ditetapkan. Label `[ASSUMPTION]` menandai usulan yang masih perlu diuji.
- Jurnal kapten sudah mencatat kejadian per slot. Statistik lintas slot, aurora dan gerhana tetap berupa ide tambahan.

## Change log

**0.12 (2026-12-29)** · Prioritas C untuk Boat Wave 0.1.3 membedakan ketukan dan geseran kamera serta menambahkan [area netral pada stik](features/boat/design.md#kontrol-sentuh).

**0.11 (2026-12-29)** · Prioritas B untuk Boat Wave 0.1.3 menambahkan indikator kebutuhan, membedakan [hantaman ombak dan benturan](features/boat/design.md#aturan) serta menampilkan [saldo dan level](features/fleet/design.md#aturan-bermain) di layar tegak.

**0.10 (2026-12-29)** · Prioritas A untuk Boat Wave 0.1.3 memperjelas [peringatan Survival](features/survival/design.md#peringatan-di-laut) dan mencegah pemain membuang stamina atau drum BBM. Autopilot berhenti saat mesin mogok.

**0.9 (2026-12-29)** · Boat Wave 0.1.2 menambahkan jeda lewat Kembali di Android dan pilihan stasiun di samping stik. Angka pada notifikasi benturan kini mengikuti perubahan [persentase lambung](features/boat/design.md#aturan) di layar.

**0.8 (2026-12-14)** · Boat Wave 0.1.1 menambahkan lokalisasi, font Asia Timur, pilihan bahasa langsung dan kompatibilitas perjalanan v1.

**0.7 (2026-12-14)** — Prototipe visual offline dan kaca lipat dapat diuji. Versi game dan format slot tetap sama.

**0.6 (2026-12-13)** — Arah visual baru dan kaca lipat pada perahu awal. Tahap perencanaan, versi game tetap 0.1.0.

**0.5 (2026-12-13)** — Prototipe Godot 4.8, status 12 fitur, hasil uji dan batas integrasi toko.

**0.4 (2026-12-13)** — Konsolidasi konsep v0.3, lima pilihan arah seni dan referensi laut ke dokumen proyek pertama.
