# Verifikasi kapal

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Tahan gas, belok, matikan mesin dan masuk ke kemudi. Pulihkan kapal pada posisi horizontal yang sama. *(test_physics.gd dan test_game.gd, test_voyage.gd memeriksa penalti setelah pemuatan ulang)*
- [x] Saat mode foto atau menu jeda terbuka, tekan B untuk kembali tanpa mengubah status mesin. Tekan B lagi ketika berlayar untuk menyalakan atau mematikan mesin. *(test_recovery.gd dengan gamepad sintetis 0 dan 1)*
- [ ] Nilai kenyamanan saat transisi di layar berponi dan dengan controller fisik. *(not proven: perlu uji lanjutan)*

## Kamera dan bentuk perahu

- [x] Pada enam kelas kapal, balik arah zoom, periksa posisi mata terhadap atap dan tempat duduk, lalu periksa kembali di kemudi. *(test_windshield.gd, kedua pengaturan kenyamanan, headless)*
- [ ] Saat kapal menanjak dan miring, ulangi zoom dengan kaca terlipat, tegak dan bergerak. Periksa seluruh lintasan terhadap bingkai, atap dan panel. *(perlu verifikasi visual seluruh kombinasi)*
- [ ] Putar perangkat antara portrait dan landscape saat menarik ikan. Periksa posisi joran, tali dan indikator tarikan. *(perlu uji di ponsel fisik)*
- [ ] Bandingkan respons belok dan garis apung semua kelas dengan masukan dan gelombang identik. *(gambar armada mencakup enam kelas, perbandingan waktu frame hanya memakai kelas awal)*
