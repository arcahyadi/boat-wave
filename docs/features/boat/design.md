# Kendali kapal dan kamera

**Status:** implemented · **Updated:** 2026-12-13 · [GDD](../../GDD.md) · [Laut](../ocean/design.md)

Pemain mengatur tenaga dan haluan untuk mendaki ombak. Kapal yang sama harus terasa berbeda ketika menghantam puncak dari depan, menyerong, atau menerima gelombang dari samping.

## Aturan

1. Gas mengatur tenaga mesin dan kemudi membelokkan kapal. Mematikan mesin menyisakan momentum, arus dan dorongan angin. Kapal tetap bisa mengapung saat memancing.
2. Bentuk lambung, beban, hambatan air dan sebaran daya apung menghasilkan pitch, roll dan yaw. Kapal bisa miring, terbalik, atau rusak akibat benturan. Horor tidak memberi gaya atau kerusakan.
3. Mulai dari belakang kapal. Zoom mendekat melewati buritan hingga posisi kemudi. Zoom keluar mengembalikan pandangan buritan. Peredaman gerak kamera menjaga cakrawala tetap terbaca.
4. [ASSUMPTION] Saat air masuk mencapai kapasitas lambung di Survival, catat satu kejadian tenggelam. Kapal terbalik yang belum kemasukan cukup air masih dapat kembali tegak.
5. Pulihkan di koordinat horizontal yang sama, tegak di permukaan saat ini. Kurangi sedikit saldo dan part lepas. [ASSUMPTION] Pertahankan kapal, upgrade terpasang, kosmetik, koleksi dan level. Pulihkan kendali sebelum bahaya aktif kembali.

## Angka uji awal

| Parameter | Usulan [ASSUMPTION] | Cek |
|---|---|---|
| Perahu motor awal | Panjang 6 m, laju jelajah 12 knot | Bandingkan respons terhadap tiga [skenario ombak](../ocean/design.md#angka-uji-awal). |
| Transisi kamera | 0,45 detik dari buritan ke kemudi | Tidak menembus kabin dan bisa dibalik saat bergerak. |
| Penalti Survival | 3% USD dibulatkan turun ke sen, 1 part lepas umum jika tersedia | Saldo kosong tetap nol. Tampilkan kerugian yang benar-benar terjadi. |
| Pemulihan | 10 detik perlindungan, mesin dapat menyala, lambung bebas air masuk | Tidak ada penalti berulang akibat ombak yang sama. |

## Kasus batas

Saat orientasi berubah, lepaskan input sentuh yang kehilangan kontak. Saat tenggelam, batalkan transaksi yang belum selesai dan simpan hasil pemulihan sekali. Memuat ulang slot tidak boleh memotong saldo lagi. Prototipe M1 memakai tombol reset pengujian tanpa ekonomi.

[Implementasi](implementation.md) · [Pengujian](testing.md)

## History

- 2026-12-13 — Prototipe Godot 4.8 berfungsi di Windows. Lihat hasil uji dan batas pengukuran pada tautan di atas.

- 2026-12-13 — Rancangan awal untuk D-003 dan D-004. Besaran penalti akan diuji bersama ekonomi Survival.
