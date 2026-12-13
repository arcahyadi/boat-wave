# Boat Wave — Roadmap pengembangan

**2026-12-13 · Tahap perencanaan.** Urutan berikut merupakan usulan berdasarkan risiko. Belum ada build atau tahap pengujian yang selesai. [GDD](GDD.md) · [TDD](TDD.md) · [Panduan seni](ART_DIRECTION.md)

| Tahap | Hasil yang bisa dimainkan | Pertanyaan utama |
|---|---|---|
| M1 | Satu kapal di laut kosong | Apakah sudut datang ombak mengubah cara pemain mengemudi? |
| M2 | Pelayaran panjang dengan perubahan cuaca | Apakah pemain bisa membaca bahaya dan menikmati waktu tenang? |
| M3 | Satu perjalanan lengkap yang dapat dilanjutkan | Apakah pemain bisa bertahan, berkembang dan kembali tanpa jaringan? |
| M4 | Dunia, koleksi dan armada yang lebih beragam | Apakah eksplorasi tetap menarik tanpa misi wajib? |
| M5 | Kandidat rilis di lima platform | Apakah layanan opsional bisa gagal tanpa merusak perjalanan? |

## M1 — Laut, kapal dan kamera

Kerjakan berurutan. Gunakan perahu sederhana dan pemicu ombak manual agar setiap percobaan dapat diulang. Tunda pembuatan toko, armada dan pulau sampai uji dasar ini menghasilkan data.

1. **Air.** Buat scene Godot 4 dengan air datar, gelombang tunggal, jam yang bisa dijeda dan penanda sampel. Jalankan [uji keselarasan](TDD.md#permukaan-air). Tambah lapisan gelombang dan buih setelah perbedaan tinggi terukur.
2. **Kapal.** Seimbangkan lambung di air tenang. Coba [skenario laut](features/ocean/design.md#angka-uji-awal) dari depan, samping dan menyerong dengan tenaga mesin yang sama. Rekam perubahan sudut, laju, kontak dengan air dan peluang pulih setelah terbalik.
3. **Kamera dan input.** Uji [kendali kapal](features/boat/design.md) dari buritan ke kemudi. Ganti portrait dan landscape saat membelok, matikan mesin dan coba kembali dengan controller atau keyboard.
4. **Perangkat.** Buat build desktop dan uji sentuh pada ponsel nyata sedini mungkin. Catat terpisah setiap perangkat yang sudah diuji dan yang masih menunggu akses. Ukur [anggaran frame](TDD.md#performa-dan-build) pada lintasan yang sama.

**Kriteria lanjut.** Penanda dan permukaan selaras sesuai target uji. Ombak depan mengangkat haluan, ombak samping memiringkan kapal. Pemain bisa mengubah hasil lintasan dengan kemudi. Zoom dan rotasi layar tidak mengatur ulang kapal. Bila performa turun, kurangi detail grafis dan ulangi lintasan sebelum menambah fitur.

## M2 — Pelayaran panjang

- Tambahkan sektor laut, siklus waktu, transisi cuaca, suara dasar, kayu, paus, peti dan sebuah pulau uji. Gunakan seed pengujian agar kejadian langka dapat ditemukan tanpa mengubah peluang permainan normal.
- Lewati batas sektor, kembali ke pulau dan ambil part. Tinggalkan area lalu kembali. Periksa kemunculan ulang objek, sisa persediaan, fase air, jarak tempuh dan penggunaan memori.
- Jalankan satu siklus siang dan malam. Bandingkan [tiga kondisi visual](ART_DIRECTION.md#alur-pembuatan-aset) dan tampilkan kejadian horor ketika kondisi kapal dicatat sebelum dan sesudahnya.

**Kriteria lanjut.** Perpindahan sektor tidak membuat kamera melompat, loot ganda atau puncak laut berpindah. Kejadian atmosferis tidak mengubah data Survival. Kayu tetap dapat dikenali pada jalur kapal.

## M3 — Perjalanan yang bisa dilanjutkan

Uji dari awal dalam mode pesawat. Buat slot Survival, pancing ikan, makan sebagian hasil, jual sisanya, dapatkan XP lalu pasang upgrade. Ulangi jalur upgrade menggunakan part temuan. Simpan, tutup aplikasi dan lanjutkan melalui Continue. Buat slot Creative terpisah.

**Kriteria lanjut.** Ukur jarak tempuh satu tangki sebelum dan sesudah kapasitasnya ditingkatkan pada rute yang sama. Koleksi tetap tercatat meski ikan dijual. Isi slot tidak saling menimpa. Tenggelam saat badai memulihkan kapal di lokasi semula dengan sekali penalti. Uji pemuatan saat saldo kosong, proses penyimpanan terakhir terputus, dan aplikasi baru kembali dari latar.

## M4 — Variasi perjalanan

Lengkapi bioma dan cuaca, tingkat kelangkaan ikan, hadiah, foto satwa, kapal baru, NPC langka, perdagangan, misi opsional, radar, autopilot, radio dan detail kabin. Uji kondisi saat pemain mengabaikan misi dan berlayar tanpa petunjuk tujuan.

**Kriteria lanjut.** Pemain bisa membeli kapal lewat hasil perjalanan, mengambil alih autopilot dan menyelesaikan transaksi NPC tanpa kehilangan barang. Seluruh saluran radio lokal berfungsi tanpa jaringan. Rekam jeda antarkejadian, waktu menuju upgrade pertama dan berapa kali kebutuhan Survival memaksa pemain berhenti.

## M5 — Kesiapan rilis

Uji layanan melalui lingkungan pengujian toko dan iklan. Bandingkan sesi tanpa jaringan, iklan ditolak, transaksi dibatalkan, konfirmasi ganda dan pembelian dipulihkan. Periksa izin penggunaan aset dan pemulihan save dari build terdahulu.

| Target | Pemeriksaan khusus | Bukti saat ini |
|---|---|---|
| Android | Portrait pertama kali, rotasi layar, sentuhan, latar, suhu | Belum diuji |
| iOS | Build Xcode, area aman, rotasi, suspend dan resume | Belum diuji |
| Windows | Keyboard, mouse, controller, perubahan ukuran jendela | Belum diuji |
| macOS | Input, skala layar, audio dan akses slot lokal | Belum diuji |
| Linux | Renderer, controller, nama berkas dan penyimpanan | Belum diuji |

**Kriteria rilis.** Catat hasil build aktual untuk tiap platform. Dari instalasi bersih, jalankan New → Save → tutup → Continue secara offline. Layanan yang tidak tersedia tidak menahan menu. Pemain tidak menerima tagihan atau hadiah ganda dari pengulangan callback. Laporkan masalah tersisa dan perangkat yang belum terwakili.
