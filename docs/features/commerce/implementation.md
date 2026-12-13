# Monetisasi di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Tanpa penyedia, kantor dermaga tersembunyi. Adapter tepercaya harus memvalidasi transaksi dan memberi harga lokal. Simpan token klaim bersama hadiah slot dan catat hak kosmetik terpisah sebelum konfirmasi. Belum ada SDK, akun merchant atau iklan nyata.

Jika penulisan profil terputus setelah hadiah tersimpan, data klaim pada slot dan cadangannya membantu memulihkan tanda terima serta waktu tunggu iklan. Saat menghapus slot, game harus lebih dulu mengamankan klaim yang masih diperlukan. Profil atau cadangan dengan versi lebih baru menghalangi perubahan layanan.

## Kode dan data

- [`game/sim/harbor_services.gd`](../../../game/sim/harbor_services.gd)
- [`game/sim/saves.gd`](../../../game/sim/saves.gd)
- [`game/ui/menus.gd`](../../../game/ui/menus.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
