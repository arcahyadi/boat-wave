# Verifikasi monetisasi

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Coba mode offline, pembatalan, duplikasi, putus koneksi, kegagalan tulis, slot berbeda dan pemulihan cat. *(test_services.gd dengan penyedia simulasi. test_game.gd memeriksa menu offline)*
- [ ] Pasang SDK layanan yang dipilih pemilik, ID produk dan unit iklan uji, lalu periksa persetujuan, pemulihan dan pembelian sandbox pada perangkat. *(not proven: perlu uji lanjutan)*
