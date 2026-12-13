# Verifikasi memancing

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Lempar kail, periksa tinggi pelampung, tarik pada sasaran, lihat ilustrasi lalu jual hasilnya. *(test_game.gd, test_album.gd merender semua spesies dan test_voyage.gd memeriksa konsumsi serta penjualan)*
- [ ] Uji keterbacaan jarum pada perangkat 30 FPS dan tingkat kesulitan menangkap dengan satu tangan. *(not proven: perlu uji lanjutan)*
