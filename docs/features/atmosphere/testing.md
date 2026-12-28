# Verifikasi suasana

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Bunyikan klakson, putar piano dan laut. Foto paus dua kali lalu periksa galeri dan bonus. *(test_sound.gd menggunakan driver Dummy dan test_album.gd menggunakan Vulkan)*
- [ ] Dengarkan hasil di speaker perangkat dan headphone. Periksa getaran pada perangkat yang mendukungnya. *(not proven: perlu uji lanjutan)*

## Radio di v0.1.2

- [x] Periksa nama tujuh pilihan radio dalam delapan bahasa, ruang untuk stik, sasaran ketuk dan banner prakiraan di portrait dan landscape. Sembunyikan HUD, masuk mode foto dan kembali ke desktop. *([test_hud.gd](../../../game/tests/test_hud.gd), 639 pemeriksaan HUD, Windows x64, Godot 4.8 headless, 29 Desember 2026)*
- [x] Periksa letak tombol pada tampilan buritan dan kemudi. *(Vulkan Mobile, Intel UHD 750, termasuk portrait 390×844, landscape 960×540 dan desktop 1280×720)*
- [x] Ketuk nama stasiun di samping stik, pilih Wave FM dan gunakan stik untuk mempercepat kapal. Ganti bahasa dan orientasi. [Ombak FM](../../media/android-radio.png) muncul di kanan stik dan ketukan membuka kembali daftar siaran. *(APK v0.1.2 offline, emulator Android 15 x86-64, 960×540 dan 540×960)*

## Kaca lipat

Prototipe lokal 14 Desember 2026. [Pengujian otomatis](../../../game/tests/test_windshield.gd) memakai slot sintetis terisolasi. Periksa [kontrol](design.md#kaca-depan-perahu-awal) juga di perangkat.

- [x] Muat data v1 tanpa kolom kaca dengan wiper hidup dan mati, tolak data lebih baru, simpan posisi tujuan dan periksa ketiga keadaan setelah proses baru. *(test_windshield.gd, fresh dan reload)*
- [x] Periksa fokus saat dijeda, tombol G dan V, klik stik, pengecatan ulang dan visibilitas kontrol pada enam kelas. *(test_windshield.gd, headless dengan gamepad sintetis)*

- [x] Periksa lebar tombol dan fokus di menu Instrumen. Periksa apakah pilihan terakhir saat jeda diterapkan setelah kembali berlayar. *(test_ui_layout.gd dan test_windshield.gd, 14 Desember 2026)*
- [x] Perbarui APK secara offline. Muat slot v1 lama, naikkan kaca, simpan, tutup proses lalu buka lagi dan aktifkan wiper. *(Emulator Android 15 x86-64, 14 Desember 2026, slot 2. Posisi kaca pulih, saldo dan part tetap sama.)*
- [x] Periksa berkas suara pengunci dan sapuan bisa diputar tanpa berulang. *(test_sound.gd dengan pengandar Dummy)*
- [ ] Uji Instrumen lewat sentuhan pada kedua orientasi saat hujan. Periksa tetesan dan sapuan ketika kamera dan kaca sama-sama bergerak. *(belum diuji di ponsel fisik)*
- [ ] Periksa volume angin dan hujan serta suara wiper pada perahu awal dan kabin tertutup. *(perlu uji dengar di perangkat)*
- [ ] Ulangi simpan saat kaca sedang bergerak pada dua salinan slot lama dengan upgrade berbeda. *(test_windshield.gd memeriksa posisi tujuan dalam snapshot, pengujian dengan data perangkat masih terbatas)*
