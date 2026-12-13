# Suasana

**Status:** changed — code pending · **Updated:** 2026-12-13 · [GDD](../../GDD.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Radio memakai musik lokal, prakiraan dan frekuensi misteri. Wiper, lampu, klakson dan mesin dapat dikendalikan dari Instrumen. Mode foto menghentikan simulasi. [ASSUMPTION] Satu bonus foto per paus per perjalanan. Album menyimpan foto PNG bersama untuk perangkat ini.

## Kaca depan perahu awal

Pemain bisa melipat kaca untuk menikmati pandangan terbuka dan menaikkannya saat hujan. Kaca hanya memengaruhi pandangan dan suara setempat. Suhu, daya tahan, kemudi dan biaya perjalanan tetap sama.

**Usulan kontrol [ASSUMPTION].** Perjalanan baru dimulai dengan kaca terlipat. Pemain mengatur kaca di menu Instrumen. Selama permainan dijeda, label langsung mengikuti pilihan terakhir dan fokus tetap pada tombol yang dipakai. Gerakan kaca dimulai saat kembali berlayar. Cuaca tidak mengubah posisi kaca dengan sendirinya.

| Tindakan | Hasil yang terlihat |
|---|---|
| Naikkan kaca | Bingkai naik di depan kemudi. Tetesan menempel pada bidang kaca saat hujan. Wiper masih diam. |
| Nyalakan wiper lewat Instrumen atau tombol V | Bila terlipat, kaca naik dahulu. Bilah menyapu tetesan hanya di bidang jangkauannya. |
| Matikan wiper | Bilah kembali ke posisi istirahat. Kaca tetap tegak. |
| Lipat kaca | Wiper berhenti dan ikut terlipat. Percikan sesaat bisa mengenai pandangan, lalu surut tanpa bekas sapuan di udara. |

**Usulan untuk slot [ASSUMPTION].** Simpan posisi tujuan kaca bersama perjalanan meskipun gerakannya belum selesai. Slot v1 tanpa posisi kaca tetap bisa dimuat. Gunakan kaca tegak bila wiper aktif dan terlipat bila wiper mati. Pertahankan fungsi kaca tetap pada kapal lain. Posisi kaca tidak ikut berpindah antar-slot melalui pengaturan perangkat.

## History

- 2026-12-13 — D-008 menambahkan kaca lipat pada perahu awal. Perilaku kontrol dan pemulihan slot masih perlu diuji.

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
