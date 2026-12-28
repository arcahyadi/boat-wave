# Verifikasi menu dan save

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Buat dua perjalanan, buka ulang proses, periksa isolasi slot, rusakkan salinan dan coba versi yang lebih tinggi. *(test_game.gd fresh dan reload serta test_voyage.gd pada folder QA yang terpisah)*
- [x] Putuskan proses setelah menyimpan dan buka kembali slot lama di emulator Android 15. Periksa saldo, part dan jarak. Keluar ke layar utama Android dari mode foto dan pastikan menu jeda terbuka saat kembali. Lihat [hasil di emulator](../../../PROGRESS.md).
- [x] Simulasikan kegagalan tulis, coba ulang, pembatalan, penolakan versi lebih baru di cadangan dan jeda ketika aplikasi kehilangan fokus. *(test_recovery.gd pada salinan di folder QA)*
- [x] Ubah bahasa dari menu judul dan ketika berlayar, pertahankan fokus, periksa format, glif, pengaturan lama, dan buka ulang game. *([test_languages.gd](../../../game/tests/test_languages.gd), 2.051 pemeriksaan awal dan 20 setelah proses baru pada 14 Desember 2026)*
- [x] Ulangi uji bahasa pada data hasil ekspor Windows, Linux, macOS dan iOS. *([check_export_data.py](../../../tools/check_export_data.py) menjalankan setiap PCK melalui editor Windows dan memeriksa katalog serta font di APK)*
- [ ] Uji suspend, penghentian proses dan pemulihan pada ponsel. Uji migrasi versi produksi setelah tersedia format penerus v1. *(not proven: perlu uji lanjutan)*

## Kembali di Android dan pembaruan v0.1.2

Pada 29 Desember 2026, jalankan APK debug di emulator Android 15 x86-64 dengan data seluler dan Wi-Fi mati. Pakai salinan slot 2 v1. Aktifkan navigasi gestur dan pastikan Android menerima geseran tepi.

- [x] Saat berlayar di v0.1.1, tampilkan bilah navigasi sistem dari tepi bawah, lalu geser dari tepi kanan ke kiri. Aplikasi tertutup. Pasang v0.1.2 di atas versi lama. Periksa sidik SHA-256 berkas slot sebelum membuka game. *(Pembaruan lewat ADB, sidik sama, saldo $212 dan tiga part tetap tersedia.)*
- [x] Ulangi gestur pada v0.1.2 dalam landscape 960×540 dan portrait 540×960. Ulangi Kembali di portrait untuk melanjutkan pelayaran. Periksa tombol Back di landscape dan navigasi dari submenu Bahasa. *(Emulator Android 15, [menu jeda](../../media/android-pause.png) terbuka dan proses tetap sama.)*
- [ ] Ulangi di POCO F5 dengan navigasi gestur. *(belum diuji pada perangkat fisik untuk v0.1.2)*
