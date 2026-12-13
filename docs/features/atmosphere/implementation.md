# Suasana di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

SeaAudio mencampur loop sesuai gas, posisi kamera, hujan dan keadaan jeda. Kamera menunggu frame yang selesai dirender tanpa HUD. SlotStore menyimpan foto dengan nama unik. Panel album memuat satu gambar per halaman.

## Kode dan data

- [`game/sound/sea_audio.gd`](../../../game/sound/sea_audio.gd)
- [`game/ui/menus.gd`](../../../game/ui/menus.gd)
- [`game/sea/weather_fx.gd`](../../../game/sea/weather_fx.gd)
- [`game/main.gd`](../../../game/main.gd)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
