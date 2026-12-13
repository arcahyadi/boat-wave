# Perjalanan

**Status:** implemented · **Updated:** 2026-12-13 · [GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Baca haluan, hindari kayu dan es, dekati persediaan dan amati paus. Pulau menyediakan stok unik yang habis sekali diambil. Semua interaksi berlangsung dari kapal. [ASSUMPTION] Peluang pulau 0,3% per sektor biasa. Peti awal berada 33 m di depan kapal.

## Pengambilan saat melintas

[ASSUMPTION] Di mobile, kapal mengambil peti dan suku cadang dalam radius 5 m. Pilih **Pengaturan → Ambil otomatis** untuk mematikan atau mengaktifkannya. Desktop memakai interaksi manual secara bawaan. Mengaktifkan kontrol sentuh di desktop tidak mengubah preferensi ini. Tombol interaksi tetap berfungsi pada jarak normal. Drum BBM, bangkai kapal, paus, pedagang dan pulau memerlukan pilihan pemain. Jeda dan mode foto menghentikan pengambilan.

## History

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
