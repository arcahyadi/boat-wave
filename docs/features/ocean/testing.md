# Verifikasi laut

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 14 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Bandingkan tinggi air pada tiga kualitas dan empat kondisi sebelum dan sesudah perpindahan acuan. *(test_gpu.gd pada Vulkan, 110.592 sampel persegi, portrait dan landscape, galat maksimum 0,0247 m. test_ocean.gd memeriksa 6.000 inversi)*
- [x] Periksa jejak saat berbelok, jeda, perpindahan acuan, buritan kering dan pergantian kapal. *(test_wake.gd, 33 pemeriksaan headless)*
- [ ] Ulangi pembacaan shader pada Android dan iOS dengan GPU fisik. *(not proven: perlu uji lanjutan)*
