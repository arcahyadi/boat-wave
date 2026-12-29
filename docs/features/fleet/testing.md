# Verifikasi ekonomi dan armada

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Pasang pancing memakai part dan mesin memakai uang, keluar lalu lanjutkan perjalanan. *(test_game.gd fresh dan reload serta test_voyage.gd pada mode Creative dan Survival)*
- [x] Periksa nama dan tingkat pancing pada konfirmasi. Hari dan jam pemasangan tetap ada di jurnal dalam delapan bahasa. *([test_voyage.gd](../../../game/tests/test_voyage.gd), Godot 4.8 headless, Windows x64, 29 Desember 2026)*
- [x] Periksa ikon kunci pas, saldo dan level di layar tegak. Ketuk saldo untuk membuka jurnal. *([test_hud.gd](../../../game/tests/test_hud.gd), Godot 4.8 headless, 540×960 dengan batas aman, 29 Desember 2026)*
- [ ] Ukur waktu memperoleh setiap kelas kapal dan daya beli setelah sesi panjang di berbagai wilayah. *(not proven: perlu uji lanjutan)*
