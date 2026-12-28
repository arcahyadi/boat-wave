# Suasana

**Status:** implemented · **Updated:** 2026-12-29 · [GDD](../../GDD.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Radio memakai musik lokal, prakiraan dan frekuensi misteri. Wiper, lampu, klakson dan mesin dapat dikendalikan dari Instrumen. Mode foto menghentikan simulasi. [ASSUMPTION] Satu bonus foto per paus per perjalanan. Album menyimpan foto PNG bersama untuk perangkat ini.

## Radio di layar sentuh

Tombol di kanan stik menampilkan ikon dan nama stasiun atau status radio saat mati. Ketuk bagian mana pun pada tombol untuk membuka daftar siaran. Pilihan mengikuti pengaturan perangkat. Di desktop, tekan R atau klik ikon radio.

## Kaca depan perahu awal

Pemain bisa melipat kaca untuk menikmati pandangan terbuka dan menaikkannya saat hujan. Kaca hanya memengaruhi pandangan dan suara setempat. Suhu, daya tahan, kemudi dan biaya perjalanan tetap sama.

Perjalanan baru dimulai dengan kaca terlipat. Buka Instrumen atau tekan G untuk menggerakkan kaca dan V untuk wiper. Pada controller, tekan stik kiri untuk kaca dan stik kanan untuk wiper. Selama permainan dijeda, label langsung mengikuti pilihan terakhir dan fokus tetap pada tombol yang dipakai. Gerakan kaca dimulai saat kembali berlayar. Cuaca tidak mengubah posisi kaca dengan sendirinya.

| Tindakan | Hasil yang terlihat |
|---|---|
| Naikkan kaca | Bingkai naik di depan kemudi. Tetesan menempel pada bidang kaca saat hujan. Wiper masih diam. |
| Nyalakan wiper lewat Instrumen atau tombol V | Bila terlipat, kaca naik dahulu. Bilah menyapu tetesan hanya di bidang jangkauannya. |
| Matikan wiper | Bilah kembali ke posisi istirahat. Kaca tetap tegak. |
| Lipat kaca | Wiper berhenti dan ikut terlipat. Percikan sesaat bisa mengenai pandangan, lalu surut tanpa bekas sapuan di udara. |

Posisi tujuan kaca tersimpan bersama perjalanan meskipun gerakannya belum selesai. Slot v1 perahu awal tanpa posisi kaca dimuat dengan kaca tegak bila wiper aktif dan terlipat bila wiper mati. Kapal lain memakai kaca tetap. Posisi kaca tidak ikut berpindah antar-slot melalui pengaturan perangkat.

## History

- 2026-12-29 · D-010 menempatkan pemilih stasiun di samping stik.

- 2026-12-14 — Kaca lipat, wiper, redaman angin dan penyimpanan per slot tersedia untuk uji offline.
- 2026-12-13 — D-008 menambahkan kaca lipat pada perahu awal. Perilaku kontrol dan pemulihan slot masih perlu diuji.

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
