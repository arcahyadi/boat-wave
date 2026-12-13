# Verifikasi kapal

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Tahan gas, belok, matikan mesin dan masuk ke kemudi. Pulihkan kapal pada posisi horizontal yang sama. *(test_physics.gd dan test_game.gd, test_voyage.gd memeriksa penalti setelah pemuatan ulang)*
- [x] Saat mode foto atau menu jeda terbuka, tekan B untuk kembali tanpa mengubah status mesin. Tekan B lagi ketika berlayar untuk menyalakan atau mematikan mesin. *(test_recovery.gd dengan gamepad sintetis 0 dan 1)*
- [ ] Nilai kenyamanan saat transisi di layar berponi dan dengan controller fisik. *(not proven: perlu uji lanjutan)*

## Rencana uji kamera dan bentuk perahu

- [ ] Dari buritan, zoom ke kemudi dan balik arah di tengah gerak saat kapal menanjak dan miring. Ulangi dengan kaca terlipat, tegak dan bergerak, serta kamera nyaman aktif dan nonaktif. Panel, bingkai dan atap tidak menembus kamera. *(belum diuji, menunggu D-008)*
- [ ] Lempar kail dan putar perangkat antara portrait dan landscape saat menarik ikan. Periksa juga desktop. Pangkal joran tetap menempel pada kapal, tali bebas dari bingkai dan indikator tarikan terbaca. *(belum diuji, menunggu prototipe visual)*
- [ ] Bandingkan kelas awal dan kapal lain dengan masukan serta laut yang sama sebelum dan sesudah perubahan. Periksa garis apung, respons belok, warna pilihan pemain dan instrumen tiap kapal. *(belum diuji, menunggu prototipe visual)*
