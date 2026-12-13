# Menu dan save di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

SlotStore menulis JSON sementara, memeriksa isi dan menyimpan versi sebelumnya dengan akhiran .bak. Slot rusak tanpa cadangan dan versi lebih tinggi diblokir. Preferences, foto dan hak kosmetik hidup terpisah. Skema v1 adalah format awal.

Saat autosave gagal, game menunda percobaan berikutnya secara bertahap. Saat simpan manual gagal, pemain dapat mencoba lagi atau membatalkan dan kembali ke permainan. Pilihan membuang progres hanya muncul setelah pemain meminta kembali ke judul atau keluar dari aplikasi.

## Kode dan data

- [`game/main.gd`](../../../game/main.gd)
- [`game/ui/menus.gd`](../../../game/ui/menus.gd)
- [`game/ui/hud.gd`](../../../game/ui/hud.gd)
- [`game/sim/saves.gd`](../../../game/sim/saves.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
