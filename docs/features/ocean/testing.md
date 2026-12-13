# Verifikasi laut

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Bandingkan tinggi air di sekitar kapal pada tiga kualitas dan empat kondisi. *(test_gpu.gd pada Vulkan, 55.296 sampel persegi, portrait dan landscape, galat maksimum 0,015 m. test_ocean.gd memeriksa 6.000 inversi)*
- [ ] Ulangi pembacaan shader pada Android dan iOS dengan GPU fisik. *(not proven: perlu uji lanjutan)*
