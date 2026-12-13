# Verifikasi suasana

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Bunyikan klakson, putar piano dan laut. Foto paus dua kali lalu periksa galeri dan bonus. *(test_sound.gd menggunakan driver Dummy dan test_album.gd menggunakan Vulkan)*
- [ ] Dengarkan hasil di speaker perangkat dan headphone. Periksa getaran pada perangkat yang mendukungnya. *(not proven: perlu uji lanjutan)*
