# Verifikasi navigasi dan npc

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Ambil misi, tangkap tiga ikan dan klaim hadiah sekali. *(test_voyage.gd memeriksa progres dan hasil misi. test_crossing.gd berlayar bebas tanpa mengambil misi)*
- [ ] Verifikasi kenyamanan pengambilalihan kemudi dari autopilot pada controller dan harga setiap mitra bersama pemain. *(not proven: perlu uji lanjutan)*
