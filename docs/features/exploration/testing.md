# Verifikasi perjalanan

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Periksa konsistensi seed, ambil peti dan perbekalan pulau lalu muat ulang. *(test_chart.gd, test_voyage.gd dan test_game.gd. test_crossing.gd mengukur perpindahan acuan)*
- [x] Aktifkan dan matikan pengambilan otomatis, uji batas jarak, jeda, foto dan pemuatan antar-slot, lalu ambil drum secara manual. *(test_pickup.gd, 72 pemeriksaan lulus pada Godot 4.8 headless)*
- [ ] Uji apakah jeda antartemuan menyenangkan selama beberapa jam dengan pemain baru. *(not proven: perlu uji lanjutan)*
