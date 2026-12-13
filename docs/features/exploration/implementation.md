# Perjalanan di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

OceanChart menghasilkan isi dari indeks sektor bertanda dan seed. Encounters memperbarui lingkungan 7 × 7 sektor. Daftar used menyimpan ID yang habis. Koordinat fisik dikembalikan mendekati nol dan fase dikompensasi saat melintasi batas.

[main.gd](../../../game/main.gd) memeriksa jarak objek setelah dunia diperbarui di setiap langkah fisika. Pengambilan otomatis memakai jalur salvage dan daftar ID yang sama dengan pengambilan manual. Pilihan tersimpan dalam [preferensi perangkat](../../../game/sim/saves.gd) dan tidak mengubah skema slot.

## Kode dan data

- [`game/world/chart.gd`](../../../game/world/chart.gd)
- [`game/world/encounters.gd`](../../../game/world/encounters.gd)
- [`game/world/props.gd`](../../../game/world/props.gd)
- [`game/world/wildlife.gd`](../../../game/world/wildlife.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
