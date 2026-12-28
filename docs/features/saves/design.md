# Menu dan save

**Status:** implemented · **Updated:** 2026-12-29 · [GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

## Aturan bermain

Di layar judul, pilih Pelayaran baru, Lanjutkan atau Kredit. Pelayaran baru membuka pilihan mode dan slot kosong. [ASSUMPTION] Tiga slot lokal, autosave 60 detik dan simpan manual. Pengaturan perangkat dibagikan, progres perjalanan terpisah. Menghapus perjalanan membutuhkan konfirmasi.

Saat Android mengirim perintah Kembali di tengah pelayaran, game melepas kendali sentuh dan membuka menu jeda meskipun HUD disembunyikan. Kembali dari menu jeda melanjutkan pelayaran. Di submenu, Kembali membuka halaman sebelumnya. Di mode foto, Kembali menutup kamera foto.

## Bahasa

Pengaturan → Bahasa berlaku untuk semua slot di perangkat ini. Pilihan Otomatis membaca bahasa perangkat. Game mendukung Bahasa Indonesia, English, Bahasa Melayu, Português (Brasil), Español, 日本語, 简体中文 dan 한국어. Bahasa perangkat lain memakai Inggris. Pemain dapat memilih bahasa secara manual di halaman judul atau saat jeda.

Teks berubah langsung tanpa memulai ulang game. Menu tetap terbuka dan perjalanan tetap dijeda. Jurnal baru mengikuti bahasa pilihan. Teks lama yang tersimpan tanpa pengenal tetap tampil seperti saat dicatat.

## History

- 2026-12-29 · D-010 mengubah perilaku Kembali saat berlayar di Android. Format slot tetap v1.

- 2026-12-14 · D-009 menambahkan delapan bahasa di versi 0.1.1. Preferensi lama dimuat dengan pilihan Otomatis.

- 2026-12-13 — Perilaku awal prototipe 0.1.0 dan skenario verifikasi.
