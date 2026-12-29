# Navigasi dan NPC

**Status:** implemented · **Updated:** 2026-12-29 · [GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Radar menampilkan objek relatif terhadap haluan. Autopilot menjaga haluan dan berhenti saat pemain mengambil alih kemudi atau [mesin mogok](../survival/design.md#persediaan-dan-mesin). Pemain bisa berbelanja dari kapal mitra dan memilih misi menangkap ikan, menjelajah atau mencari peti. [ASSUMPTION] Harga ikan di mitra 125% dari nilai dasar. Misi tidak menghalangi pelayaran bebas.

## History

- 2026-12-29 — Selaraskan status autopilot dengan kondisi mesin di Survival.

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
