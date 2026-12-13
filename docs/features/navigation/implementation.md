# Navigasi dan NPC di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Pilot membandingkan sudut arah di bidang XZ dan memberi perintah ke kemudi yang sama. Radar memakai posisi lokal relatif. Kapal NPC memiliki radius interaksi. Penghitung misi menyimpan nilai awal dan membayar saat pemain menagih.

## Kode dan data

- [`game/main.gd`](../../../game/main.gd)
- [`game/world/encounters.gd`](../../../game/world/encounters.gd)
- [`game/ui/hud.gd`](../../../game/ui/hud.gd)
- [`game/sim/voyage.gd`](../../../game/sim/voyage.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
