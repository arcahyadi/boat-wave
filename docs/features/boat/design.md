# Kendali kapal dan kamera

**Status:** implemented · **Updated:** 2026-12-29 · [GDD](../../GDD.md) · [Laut](../ocean/design.md)

Pemain mengatur tenaga dan haluan untuk mendaki ombak. Kapal yang sama harus terasa berbeda ketika menghantam puncak dari depan, menyerong, atau menerima gelombang dari samping.

## Aturan

1. Gas mengatur tenaga mesin dan kemudi membelokkan kapal. Mematikan mesin menyisakan momentum, arus dan dorongan angin. Kapal tetap bisa mengapung saat memancing.
2. Bentuk lambung, beban, hambatan air dan sebaran daya apung menghasilkan pitch, roll dan yaw. Kapal bisa miring, terbalik, atau rusak akibat benturan. Horor tidak memberi gaya atau kerusakan.
3. Mulai dari belakang kapal. Zoom mendekat melewati buritan hingga posisi kemudi. Zoom keluar mengembalikan pandangan buritan. Peredaman gerak kamera menjaga cakrawala tetap terbaca.
4. [ASSUMPTION] Saat air masuk mencapai kapasitas lambung di Survival, catat satu kejadian tenggelam. Kapal terbalik yang belum kemasukan cukup air masih dapat kembali tegak.
5. Pulihkan di koordinat horizontal yang sama, tegak di permukaan saat ini. Kurangi sedikit saldo dan part lepas. [ASSUMPTION] Pertahankan kapal, upgrade terpasang, kosmetik, koleksi dan level. Pulihkan kendali sebelum bahaya aktif kembali.

Notifikasi membedakan benturan dengan objek dan hantaman ombak. Keduanya menunjukkan selisih antara angka lambung yang terlihat sebelum dan sesudah benturan. Jika lambung turun dari 84% ke 70%, pemain melihat pengurangan 14%. Simulasi tetap menghitung pecahan agar kerusakan kecil terakumulasi. Jika Persediaan menunjukkan lambung dan mesin sama-sama 100%, tombol perbaikan tidak menghabiskan kit.

## Kontrol sentuh

Ketuk kompas atau panel kecepatan untuk membuka Instrumen. Ketuk saldo untuk membuka Buku pelaut. Pemain juga bisa mulai menggeser kamera dari ketiga panel itu. Ketukan berlaku jika jari dilepas di panel yang sama. Geseran yang kembali ke titik awal dan gerakan mencubit untuk zoom membatalkan ketukan.

Saat [memancing](../fishing/design.md#aturan-bermain), geser panel tunggu untuk melihat sekitar. Ketuk untuk menarik kembali kail. Jika ikan menyambar ketika jari masih menyentuh layar, angkat jari lalu ketuk lagi saat jarum berada di bagian emas. Game membaca ketukan baru itu segera saat jari menyentuh layar.

[ASSUMPTION] Toleransi gerak ketukan dan radius area netral stik masing-masing 10 satuan HUD. Skala layar menentukan jumlah piksel fisik. Dari tepi area netral, respons stik meningkat secara linier hingga penuh pada jarak 55 satuan dari pusat. Getaran jari di area netral menjaga autopilot dan pancing tetap aktif.

## Perahu awal

Perahu motor awal mendapat [kaca depan lipat](../atmosphere/design.md#kaca-depan-perahu-awal). Tentukan bentuk lambung, ruang kemudi dan posisi perlengkapan berdasarkan kebutuhan berlayar dan memancing. Dari buritan pemain bisa mengikuti gerak joran dan ombak. Dari kemudi, roda, kompas dan jarum bergerak sesuai keadaan kapal. Sepanjang zoom, kamera harus bebas dari perlengkapan, kaca dan bingkai, termasuk ketika haluan terangkat.

Perubahan bentuk mengikuti garis apung dan titik tumpu kapal yang ada. Pertahankan kelas awal, warna pilihan pemain, harga, upgrade, daya apung dan respons kemudi. Kapal nelayan berikutnya tetap kelas tersendiri. Lihat [panduan seni](../../ART_DIRECTION.md#kapal-dan-dunia).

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

- 2026-12-29 · D-013 membedakan ketukan panel dari geseran kamera. Stik mengabaikan gerakan kecil di pusatnya.
- 2026-12-29 · Bedakan sumber benturan di HUD. Lihat juga [kerusakan saat kebutuhan Survival kritis](../survival/design.md#peringatan-di-laut).
- 2026-12-29 · Indikator lambung, persediaan dan notifikasi benturan memakai pembulatan yang sama.

- 2026-12-14 — D-007 dan D-008 tersedia pada prototipe lokal. Posisi mata kemudi mengikuti kapal saat melewati puncak.
- 2026-12-13 — D-007 dan D-008 mempertahankan kebebasan desain kapal dan menambahkan kaca lipat pada perahu awal. Prototipe 0.1.0 masih memakai kaca tetap.
- 2026-12-13 — Prototipe Godot 4.8 berfungsi di Windows. Lihat hasil uji dan batas pengukuran pada tautan di atas.

- 2026-12-13 — Rancangan awal untuk D-003 dan D-004. Besaran penalti akan diuji bersama ekonomi Survival.
