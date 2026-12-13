# Laut di Godot 4.8

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

SeaField menyimpan waktu simulasi, enam fase, arus dan amplop ombak raksasa. Sampel fisika membalik perpindahan horizontal. Shader memakai fase yang sama pada kisi berjarak variabel. Waktu berhenti di menu dan mode foto.

## Kode dan data

- [`game/sea/field.gd`](../../../game/sea/field.gd)
- [`game/sea/gerstner.gdshaderinc`](../../../game/sea/gerstner.gdshaderinc)
- [`game/sea/ocean.gd`](../../../game/sea/ocean.gd)
- [`game/sea/surface.gdshader`](../../../game/sea/surface.gdshader)

Lihat [arsitektur dan urutan pembaruan](../../ARCHITECTURE.md) untuk interaksi dengan fitur lain.
