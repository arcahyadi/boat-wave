# Verifikasi survival

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Tenggelam di Survival, simpan hasil pemulihan dan pastikan penalti tidak berulang. Coba kerusakan di Creative. *(test_voyage.gd memeriksa jumlah, koordinat, perlindungan dan kekebalan Creative)*
- [ ] Ukur frekuensi jeda kebutuhan dan waktu kembali berlayar pada sesi panjang tanpa bantuan. *(not proven: perlu uji lanjutan)*
