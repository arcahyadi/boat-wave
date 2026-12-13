# Ekonomi dan armada di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Katalog berisi harga dan batas per tingkat. Saldo disimpan dalam sen. Voyage.fit menyesuaikan daya, kemudi, peredaman dan jangkauan lampu. Shipyard membuat lambung dan perlengkapan, Skiff menghitung massa dan momen inersia sesuai dimensi.

## Kode dan data

- [`game/sim/catalog.gd`](../../../game/sim/catalog.gd)
- [`game/sim/voyage.gd`](../../../game/sim/voyage.gd)
- [`game/boat/shipyard.gd`](../../../game/boat/shipyard.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
