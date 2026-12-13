# Langit dan cuaca di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

MarineWeather menggabungkan seed, periode dan wilayah. Keadaan cuaca mengatur amplitudo, awan, kabut, hujan, kilat dan suara. Peringatan ombak menghitung jarak ke garis puncak dalam meter dari posisi kapal.

## Kode dan data

- [`game/world/weather.gd`](../../../game/world/weather.gd)
- [`game/sea/sky.gdshader`](../../../game/sea/sky.gdshader)
- [`game/sea/weather_fx.gd`](../../../game/sea/weather_fx.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
