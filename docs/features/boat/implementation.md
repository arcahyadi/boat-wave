# Kapal di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Skiff adalah RigidBody3D dengan delapan titik apung. Gaya tiap titik menimbulkan momen terhadap pusat massa. Kemudi memakai laju relatif dan arah dorong. ChaseView menginterpolasi kamera di atas buritan ke kemudi dan menjaga jarak terhadap ombak.

## Kode dan data

- [`game/boat/skiff.gd`](../../../game/boat/skiff.gd)
- [`game/boat/chase.gd`](../../../game/boat/chase.gd)
- [`game/boat/controls.gd`](../../../game/boat/controls.gd)
- [`game/boat/shipyard.gd`](../../../game/boat/shipyard.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
