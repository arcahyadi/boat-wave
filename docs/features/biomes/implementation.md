# Bioma dan misteri di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Indeks bioma berasal dari posisi logis. Kabut, arus dan pencahayaan berubah, Teluk Pendar memberi emisi pada buih saat malam. Penampakan diabaikan oleh tabrakan, radar dan interaksi. Pemunculan objek uji dibatasi ke Creative.

## Kode dan data

- [`game/world/chart.gd`](../../../game/world/chart.gd)
- [`game/world/weather.gd`](../../../game/world/weather.gd)
- [`game/world/encounters.gd`](../../../game/world/encounters.gd)
- [`game/sea/ocean.gd`](../../../game/sea/ocean.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
