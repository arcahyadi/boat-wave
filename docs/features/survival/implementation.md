# Survival di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Voyage.step memajukan kebutuhan per detik dan meneruskan beban serta daya ke Skiff. recover menyiapkan pose tegak, mesin, persediaan minimum dan masa perlindungan. Snapshot menggunakan pose tertunda jika perpindahan belum diproses fisika.

## Kode dan data

- [`game/sim/voyage.gd`](../../../game/sim/voyage.gd)
- [`game/boat/skiff.gd`](../../../game/boat/skiff.gd)
- [`game/main.gd`](../../../game/main.gd) menghubungkan mesin, autopilot dan kendali pemain.
- [`game/world/encounters.gd`](../../../game/world/encounters.gd) mendahulukan sasaran lain saat tangki penuh.
- [`game/ui/hud.gd`](../../../game/ui/hud.gd) memilih peringatan dan menempatkan indikator kebutuhan di atas panel kecepatan. Indikator membaca data perjalanan tanpa menambah bidang pada slot.
- [`game/ui/ink.gd`](../../../game/ui/ink.gd) menggambar simbol kebutuhan, lambung retak dan kunci pas.
- [`game/ui/menus.gd`](../../../game/ui/menus.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
