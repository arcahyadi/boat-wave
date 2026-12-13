# Perjalanan di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

OceanChart menghasilkan isi dari indeks sektor bertanda dan seed. Encounters memperbarui lingkungan 7 × 7 sektor. Daftar used menyimpan ID yang habis. Koordinat fisik dikembalikan mendekati nol dan fase dikompensasi saat melintasi batas.

## Kode dan data

- [`game/world/chart.gd`](../../../game/world/chart.gd)
- [`game/world/encounters.gd`](../../../game/world/encounters.gd)
- [`game/world/props.gd`](../../../game/world/props.gd)
- [`game/world/wildlife.gd`](../../../game/world/wildlife.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
