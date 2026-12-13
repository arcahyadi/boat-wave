# Verifikasi menu dan save

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Buat dua perjalanan, buka ulang proses, periksa isolasi slot, rusakkan salinan dan coba versi yang lebih tinggi. *(test_game.gd fresh dan reload serta test_voyage.gd pada folder QA yang terpisah)*
- [x] Putuskan proses setelah menyimpan dan buka kembali slot lama di emulator Android 15. Periksa saldo, part dan jarak. Keluar ke layar utama Android dari mode foto dan pastikan menu jeda terbuka saat kembali. Lihat [hasil di emulator](../../../PROGRESS.md).
- [x] Simulasikan kegagalan tulis, coba ulang, pembatalan, penolakan versi lebih baru di cadangan dan jeda ketika aplikasi kehilangan fokus. *(test_recovery.gd pada salinan di folder QA)*
- [ ] Uji suspend, penghentian proses dan pemulihan pada ponsel. Uji migrasi versi produksi setelah tersedia format penerus v1. *(not proven: perlu uji lanjutan)*
