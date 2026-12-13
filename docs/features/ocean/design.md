# Laut dan ombak

**Status:** implemented · **Updated:** 2026-12-13 · [GDD](../../GDD.md) · [Model teknis](../../TDD.md#permukaan-air)

Pemain melihat puncak mendekat, memilih haluan, lalu merasakan akibatnya ketika lambung naik dan turun. Pada layar kecil, bentuk gelombang dan arah buih harus cukup jelas untuk membuat keputusan itu tanpa indikator tambahan.

## Aturan

1. Pertahankan gelombang panjang ketika riak kecil, angin dan pencahayaan berubah. Transisi cuaca tidak mengulang fase gelombang dari awal.
2. Ombak yang mengangkat kapal harus terlihat dari kedua kamera. Buih menumpuk di puncak curam lalu meluruh. Riak halus tidak mengangkat kapal.
3. Laut dapat bergeser dari tenang ke ombak kecil, sedang, besar dan ekstrem. Ombak raksasa yang langka bisa muncul terpisah dari badai. Puncaknya bergerak menuju kapal dan bisa dihadapi dengan mengubah haluan.
4. [ASSUMPTION] Untuk uji pertama, pemicu manual menghasilkan satu ombak besar dari depan atau samping. Pembangkitan acak ditambahkan setelah ukuran dan waktunya bisa dinilai berulang kali.
5. Di perjalanan panjang, kayu, paus, persediaan dan daratan dapat muncul di kejauhan. Daratan paling sulit dijumpai. Pemain mengambil persediaan terbatas melalui menu saat kapal mendekat.

## Angka uji awal

Semua angka berikut [ASSUMPTION]. Tinggi diukur dari lembah ke puncak untuk gelombang uji tunggal, sebelum lapisan lain ditambahkan.

| Skenario | Tinggi | Periode | Yang diamati |
|---|---|---|---|
| Tenang | 0,4 m | 5 detik | Perahu mengapung dan cakrawala mudah diikuti. |
| Laut besar | 3 m | 8 detik | Haluan terangkat dari depan, kapal berguling ke samping saat melintang. |
| Puncak ekstrem | 8 m | Satu lintasan, tampak 12 detik sebelum tiba | Pemain sempat memutar kemudi. Puncak berlalu tanpa perubahan tinggi mendadak. |

## Kasus batas

Jeda menghentikan waktu simulasi. Setelah berganti kualitas, orientasi, atau titik acuan dunia, puncak yang sedang lewat harus terus bergerak dari posisi yang sama. Saat memuat save, pertahankan posisi dan fase kejadian yang disimpan.

[Implementasi](implementation.md) · [Pengujian](testing.md)

## History

- 2026-12-13 — Prototipe Godot 4.8 berfungsi di Windows. Lihat hasil uji dan batas pengukuran pada tautan di atas.

- 2026-12-13 — Rancangan awal untuk D-002. Peluang kejadian dan kurva badai menunggu uji pelayaran.
