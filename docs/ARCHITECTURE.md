# Arsitektur prototipe 0.1.0

**13 Desember 2026** · [GDD](GDD.md) · [Rancangan teknis](TDD.md) · [Verifikasi](ROADMAP.md) · [Catatan progres](../PROGRESS.md)

## Memulai

Buka [project.godot](../game/project.godot) menggunakan Godot 4.8 stable standar dengan GDScript, renderer Mobile dan Jolt 3D. Scene [main.tscn](../game/main.tscn) memuat [main.gd](../game/main.gd). Satu pohon scene dipakai untuk layar judul dan pelayaran. Semua aset yang diperlukan ada di dalam proyek.

## Urutan simulasi

1. Layar judul memakai laut terpisah dan kapal yang dibekukan. Layar pemilihan memanggil `begin` dengan slot baru atau hasil validasi slot lama.
2. Pada 60 langkah fisika per detik, [HelmInput](../game/boat/controls.gd) menyatukan keyboard, gamepad dan stik sentuh. Kendali manual melepaskan autopilot. [Voyage](../game/sim/voyage.gd) memajukan jam, kebutuhan, kerusakan dan hadiah. Menu dan mode foto menghentikan langkah ini.
3. [Cuaca](../game/world/weather.gd) memilih parameter laut berdasarkan seed, waktu dan wilayah. [SeaField](../game/sea/field.gd) mengirim fase yang sama ke delapan titik apung [Skiff](../game/boat/skiff.gd) dan [shader Gerstner](../game/sea/gerstner.gdshaderinc). Sampel memasukkan amplop ombak raksasa dan inversi perpindahan horizontal.
4. [Encounters](../game/world/encounters.gd) menjaga daftar sektor dan menguji jarak interaksi. Di luar 768 m lokal, pangkal koordinat digeser per kelipatan 1.024 m. Variabel offset di slot mempertahankan posisi logis dunia.
5. Setiap frame, kamera, model, material laut, kabin, cuaca visual dan HUD mengikuti simulasi. Audio menyesuaikan volume dan nada. Mode foto mempertahankan kamera aktif dan menunggu gambar tanpa HUD sebelum menyimpan PNG.

## Batas data

| Berkas dalam `user://` | Isi | Perilaku |
|---|---|---|
| `voyage-1.json` sampai `voyage-3.json` | Progres v1, pose, kecepatan, offset, cuaca, seed, hasil dan ID klaim | Salinan sebelumnya di `.bak`. Hapus satu slot melalui konfirmasi. |
| `preferences.json` | Volume, radio, kualitas, getaran, orientasi dan kamera | Dipakai bersama antar-slot. |
| `photos/BoatWave-*.png` | Gambar dari mode foto | Album lokal lintas slot. Menghapus slot tidak menghapus PNG. |
| `harbor-receipts.json` | Kosmetik, ringkasan transaksi dan jeda hadiah | Hanya terbentuk jika penyedia terpasang dan ada transaksi terverifikasi. |

[SlotStore](../game/sim/saves.gd) memeriksa hasil tulis berkas sementara sebelum rotasi. Versi yang lebih baru ditolak. Saat memakai cadangan valid, slot dapat disimpan ulang. Uji migrasi di salinan data terisolasi ketika ada format baru. Tes yang ada memeriksa v1, cadangan rusak dan penolakan versi lebih tinggi. Belum ada format pendahulu produksi.

[HarborServices](../game/sim/harbor_services.gd) hanya menerima callback dari adapter yang dipasang aplikasi. Penyedia produksi harus memverifikasi bukti pembelian, menyampaikan harga lokal dan menyelesaikan transaksi setelah data tersimpan. Penyedia dalam [tes](../game/tests/test_services.gd) merupakan simulasi. Tanpa adapter, menu toko disembunyikan.

## Pengujian dan build

- [tools/test.ps1](../tools/test.ps1) memeriksa dokumen, struktur, impor, kompilasi, audio, simulasi, integrasi, simpan dan pemuatan. `-Graphics` menambah pembacaan GPU dan album. `-Long` menjalankan 144.000 langkah. Log berada di `.tools/qa/`. Status gagal pada kontrol negatif merupakan hasil yang diharapkan.
- [tools/export.ps1](../tools/export.ps1) menjalankan [preset](../game/export_presets.cfg) dan memeriksa waktu berkas, status proses dan error. Direktori `builds/` dan SDK lokal dikecualikan dari Git. Folder [tests](../game/tests) diabaikan pada ekspor.
- [Batas verifikasi perangkat](ROADMAP.md#m5--kesiapan-rilis) dicatat terpisah dari hasil ekspor. Aset orisinal dan lisensi pihak ketiga ada di [panduan seni](ART_DIRECTION.md).
