# Survival di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Voyage.step memajukan kebutuhan per detik dan meneruskan beban serta daya ke Skiff. recover menyiapkan pose tegak, mesin, persediaan minimum dan masa perlindungan. Snapshot menggunakan pose tertunda jika perpindahan belum diproses fisika.

## Kode dan data

- [`game/sim/voyage.gd`](../../../game/sim/voyage.gd)
- [`game/boat/skiff.gd`](../../../game/boat/skiff.gd)
- [`game/ui/menus.gd`](../../../game/ui/menus.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
