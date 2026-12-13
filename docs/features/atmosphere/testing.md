# Verifikasi suasana

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Bunyikan klakson, putar piano dan laut. Foto paus dua kali lalu periksa galeri dan bonus. *(test_sound.gd menggunakan driver Dummy dan test_album.gd menggunakan Vulkan)*
- [ ] Dengarkan hasil di speaker perangkat dan headphone. Periksa getaran pada perangkat yang mendukungnya. *(not proven: perlu uji lanjutan)*

## Rencana uji kaca lipat

Uji [usulan kontrol](design.md#kaca-depan-perahu-awal) pada perahu awal. Pisahkan hasil dari kaca tetap di prototipe 0.1.0.

- [ ] Jalankan setiap tindakan melalui Instrumen di portrait dan landscape. Periksa fokus dan ukuran tombol sesuai [uji tata letak](../../../game/tests/test_ui_layout.gd). Ubah pilihan dua kali saat jeda. Setelah menu ditutup, cocokkan hasil dengan pilihan terakhir dan tombol V saat berlayar. *(belum diuji, menunggu D-008)*
- [ ] Saat hujan, lipat dan naikkan kaca dari kedua kamera. Tetesan, bilah dan sapuan bergerak bersama bingkai. Perubahan cuaca atau zoom tidak mengaktifkan wiper. Periksa suara dari kemudi sesuai bentuk kabin. *(belum diuji, perlu render dan dengar langsung)*
- [ ] Muat salinan slot v1 dengan wiper hidup dan mati. Simpan dan buka ulang tiga keadaan yang sah, termasuk kaca tegak dengan wiper mati. Coba simpan di tengah gerakan. Periksa dua slot secara bergantian, warna, upgrade dan posisi kapal. *(belum diuji, perlu salinan data lama dan proses baru)*
- [ ] Pastikan perubahan kaca saja ikut tersimpan. Ulangi [uji penyimpanan](../saves/testing.md) untuk memastikan slot versi lebih baru terlindungi dan profil transaksi v1 tetap terbaca. *(belum diuji, validasi slot dan profil saat ini berbagi nomor versi)*
- [ ] Pindah ke kapal dengan kaca tetap lalu kembali. Ulangi setelah mengganti warna. Kaca dan wiper tetap sesuai kapal aktif, tanpa bilah melayang atau kontrol lipat pada kaca tetap. *(belum diuji, menunggu D-008)*
