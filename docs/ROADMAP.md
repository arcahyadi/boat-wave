# Boat Wave — Roadmap pengembangan

**2026-12-29 · Prototipe 0.1.2.** M1 sampai M4 bisa diuji dalam game. M5 memprioritaskan verifikasi versi offline pada perangkat. Lihat [arsitektur](ARCHITECTURE.md) dan [catatan uji](../PROGRESS.md). [GDD](GDD.md) · [TDD](TDD.md) · [Panduan seni](ART_DIRECTION.md)

| Tahap | Hasil yang bisa dimainkan | Pertanyaan utama |
|---|---|---|
| M1 | Satu kapal di laut kosong | Apakah sudut datang ombak mengubah cara pemain mengemudi? |
| M2 | Pelayaran panjang dengan perubahan cuaca | Apakah pemain bisa membaca bahaya dan menikmati waktu tenang? |
| M3 | Satu perjalanan lengkap yang dapat dilanjutkan | Apakah pemain bisa bertahan, berkembang dan kembali tanpa jaringan? |
| M4 | Dunia, koleksi dan armada yang lebih beragam | Apakah eksplorasi tetap menarik tanpa misi wajib? |
| M5 | Kandidat rilis di lima platform | Apakah layanan opsional bisa gagal tanpa merusak perjalanan? |

## Kendali di ponsel

Pada v0.1.2, [uji Kembali](features/saves/testing.md) saat berlayar dan saat menu terbuka. Periksa [nama stasiun](features/atmosphere/testing.md) di samping stik pada kedua orientasi. Saat menabrak, cocokkan [kerusakan lambung](features/boat/testing.md) dengan selisih angka di layar.

## Delapan bahasa offline

Pada v0.1.1, buka **Pengaturan → Bahasa** di judul atau saat jeda. [Uji bahasa](features/saves/testing.md) mencakup pergantian bahasa tanpa memuat ulang perjalanan dan penyimpanan preferensi setelah proses baru. [Progres](../PROGRESS.md) memisahkan hasil editor, pemeriksaan arsip dan pengujian APK. Tabel performa di bawah berasal dari v0.1.0.

## Prototipe visual

**14 Desember 2026.** Prototipe lokal tersedia untuk penilaian offline. [Skrip perbandingan](../tools/visual_check.py) merekam lintasan pada versi awal dan baru. [Penampil](../tools/compare_visuals.py) memeriksa kecocokan posisi, waktu, cuaca, kualitas dan ukuran gambar lalu membuat galeri lokal. Lihat [hasil uji](../PROGRESS.md).

**Usulan sebelum menuntaskan M5 [ASSUMPTION].** Uji [arah baru](ART_DIRECTION.md) pada perahu motor awal di Godot 4.8 dengan renderer Mobile. Mulai dengan model dan kamera yang ada agar pengaruh cahaya, air dan bahan bisa dinilai tersendiri. Gunakan kegiatan khas Boat Wave seperti memancing di air tenang, mendekati peti saat senja dan menghindari kayu terapung saat badai malam.

| Urutan | Yang disiapkan | Syarat untuk lanjut |
|---|---|---|
| 1. Perbandingan awal | Rekam versi 0.1.0 dengan seed, posisi, masukan, waktu, cuaca, resolusi dan kualitas yang dicatat. Gunakan salinan slot. | Lintasan yang sama bisa diulang dari buritan dan kemudi. Simpan hasil pengukuran sebelum mengganti tampilan. |
| 2. Laut dan cahaya | Kerjakan warna langit, kedalaman air, pantulan dan bayangan. Perhalus buih di puncak, jejak mesin dan percikan saat benturan. | Periksa tiga kondisi dari posisi kamera yang sama. Buih mengikuti puncak fisik. Ulangi [uji keselarasan](TDD.md#permukaan-air) setelah pindah sektor dan berganti kualitas. |
| 3. Bahan dan cuaca | Bedakan bahan kering dan basah pada model yang sama. Padukan cahaya panel, hujan dan kabut. Uji HUD aktif dan tersembunyi. | Pemilik bisa menilai perbedaan tampilan tanpa perubahan bentuk kapal. Pemain tetap bisa memancing, membaca arah dan melihat rintangan di antara kilat. |
| 4. Kapal dan kamera | Sesuaikan desain perahu dengan fungsi, posisi joran, panel dan [kaca lipat](features/atmosphere/design.md#kaca-depan-perahu-awal). | [Uji kaca](features/atmosphere/testing.md) dan [uji kamera](features/boat/testing.md) lulus. Pandangan ke puncak berikutnya tetap terbuka saat berpindah dari buritan ke kemudi. |
| 5. Penilaian | Sajikan [gambar sebelum dan sesudah](ART_DIRECTION.md#alur-pembuatan-aset), rekaman gameplay tanpa potongan saat mendaki ombak dan prototipe yang bisa dimainkan. | Pemilik menilai kehangatan saat tenang, skala badai dan kenyamanan kemudi. Perbaiki bagian yang gagal sebelum memperluas ke armada dan bioma lain. |

**Layar dan biaya render.** Bandingkan portrait dengan sentuhan, landscape dan desktop. Pertahankan bentuk ombak, siluet kapal, bidang sapuan wiper serta keterbacaan peringatan di semua tingkat. Gunakan tingkat kualitas laut yang sudah tersedia.

| Kualitas | Prioritas visual yang diuji [ASSUMPTION] |
|---|---|
| Rendah | Bedakan air dalam, lereng dan puncak melalui warna, kilau sederhana dan buih dekat kapal. Jaga nuansa hangat dengan cahaya langit dan panel. |
| Sedang | Tambahkan detail riak, bayangan dekat, pantulan pada bahan basah dan percikan saat haluan menghantam air. |
| Tinggi | Uji pantulan yang lebih rinci, jejak buih yang bertahan lebih lama dan kabut berlapis. Ukur biaya tiap efek secara terpisah. |

[Pengukuran lintasan](../game/tests/bench.gd) memberi rata-rata dan persentil ke-95 waktu frame. Ukur juga saat memandang dari kemudi dalam hujan. Jika melampaui [anggaran per perangkat](TDD.md#performa-dan-build), kurangi pantulan, jumlah percikan dan bayangan jauh lalu ulangi lintasan. Catat hasil ponsel fisik secara terpisah.

**Batas tahap pertama.** Pertahankan ekonomi, indeks armada, kendali kapal, fisika ombak dan progres offline. Tunda perubahan menyeluruh pada menu, armada, NPC dan bioma hingga prototipe dinilai. Persyaratan perangkat dan layanan pada [M5](#m5--kesiapan-rilis) tetap berlaku.

**Validasi warna dan tinggi air.** [Uji GPU](../game/tests/test_gpu.gd) membaca tinggi gelombang dari warna yang dihasilkan [shader pengukuran](../game/tests/water_probe.gdshader). Pisahkan koreksi warna sinematik dari keluaran pengukuran. Periksa juga gambar permainan biasa untuk memastikan buih dan badan kapal sejajar dengan gelombang yang diukur.

## Hasil terukur pada Windows

14 Desember 2026, Godot 4.8 stable, Windows x64, Vulkan Mobile, Intel UHD 750. Perintah `.\tools\test.ps1 -Graphics -Long` menyatukan pengujian headless dan GPU.

| Pengukuran | Hasil |
|---|---|
| Kesesuaian tinggi air | 6.000 inversi CPU dengan galat maksimum 0,00169 m. [Uji GPU](features/ocean/testing.md) sebelum dan sesudah perpindahan acuan lulus. Selisih maksimum 0,0247 m. |
| Generasi | 320 seed, 72.706 lokasi termasuk 255 pulau dan 1.798 paus, tanpa pelanggaran pemeriksaan posisi. |
| Perjalanan | 144.000 langkah fisika, 9.557,4 m, empat wilayah, enam cuaca, sembilan perpindahan acuan. Memori statis dari 111,6 menjadi 113,4 MiB. |
| Menu, foto dan save | 960 pemeriksaan tombol, 474 pemeriksaan HUD, 401 pemeriksaan pemulihan dan 76 pemeriksaan pickup. 41 pemeriksaan album dan spesies melalui Vulkan. 29 pemeriksaan bermain dan tiga pemeriksaan proses baru. |
| Survival | Dua [pelayaran simulasi](features/survival/testing.md) 40 menit pada seed 5819 mencapai 16,77 km dan 17,45 km. Keduanya memuat kembali slot QA. |
| Layanan opsional | 96 pemeriksaan dengan penyedia simulasi. Sandbox toko sesungguhnya belum terhubung. |

[Pengujian isi paket](../tools/check_export_data.py) memuat PCK Windows, Linux, macOS dan iOS satu per satu dengan editor Godot 4.8 di Windows serta skrip uji eksternal. Tiap paket lulus uji bermain (29 pemeriksaan dan tiga saat buka ulang) serta kaca lipat (3.017 pemeriksaan dan sembilan saat buka ulang). Hasil per sistem operasi dicatat terpisah di M5.

### Performa visual

**Intel UHD 750, 1280×720, 14 Desember 2026.** Pada mesin ini, pilih Rendah jika prioritasnya kelancaran 60 FPS. Hanya Rendah yang menyelesaikan setidaknya 95% frame dalam 16,67 ms pada kedua skenario. Semua preset memenuhi batas 33,33 ms untuk p95. Pengujian ponsel fisik masih diperlukan.

Perbandingan memakai Godot 4.8 stable 6b1d9928d di Windows dengan renderer Vulkan Mobile, VSync mati, audio Dummy, langkah simulasi tetap 60 Hz dan seed 57001. Versi awal berasal dari `875e23a`. Skenario [benchmark](../game/tests/bench.gd) buritan dimulai pukul 07.00. Skenario kemudi dimulai pukul 23.12 dengan lampu dan wiper aktif. Keduanya memakai badai dan ombak besar. Bandingkan versi pada baris yang sama karena kondisi kamera dan pencahayaan berbeda antarbaris.

Pengukuran awal memakai dua putaran masing-masing 240 frame. Untuk mencakup bagian badai yang lebih panjang, uji ulang memakai dua putaran masing-masing 720 frame dengan urutan versi dibalik pada putaran kedua. Setiap proses melewati 65 frame pemanasan. Tabel memakai uji ulang. Rerata dan p95 dihitung dari gabungan 1.440 frame per versi pada tiap baris. P95 adalah waktu yang mencakup 95% frame tercepat.

| Kamera | Kualitas | Rerata awal | Rerata baru | P95 awal | P95 baru | Frame baru di atas 16,67 ms |
|---|---|---:|---:|---:|---:|---:|
| Buritan | Rendah | 8,50 ms | 5,81 ms | 14,79 ms | 12,00 ms | 0,0% |
| Buritan | Sedang | 10,21 ms | 11,02 ms | 17,37 ms | 18,46 ms | 18,3% |
| Buritan | Tinggi | 10,62 ms | 13,19 ms | 18,54 ms | 20,91 ms | 38,1% |
| Kemudi | Rendah | 8,97 ms | 6,89 ms | 16,45 ms | 14,23 ms | 0,1% |
| Kemudi | Sedang | 11,96 ms | 14,37 ms | 19,94 ms | 22,37 ms | 42,0% |
| Kemudi | Tinggi | 12,80 ms | 17,50 ms | 20,78 ms | 25,27 ms | 51,8% |

Versi awal memakai skala 3D 100% dan MSAA 2× di semua preset. [Pengaturan baru](../game/main.gd) memakai 76% tanpa MSAA di Rendah, 90% dengan MSAA 2× di Sedang, serta 100% dengan MSAA 2× di Tinggi. HUD tetap pada resolusi keluaran. Di kemudi Tinggi, waktu GPU rata-rata naik dari 11,77 ke 16,61 ms dan penggunaan memori video dari 107,3 ke 121,1 MiB.

**Kontrol pada resolusi penuh.** Ketika skala 3D dan MSAA versi baru disamakan dengan versi awal, rerata Rendah menjadi 8,51 ms di buritan dan 11,43 ms di kemudi. Pada Sedang hasilnya 12,09 ms dan 15,81 ms. Penghematan di Rendah terutama berasal dari skala 3D dan antialiasing yang lebih ringan.

**Uji terpisah dari kemudi pada kualitas Tinggi.** Acuan diukur ulang di awal dan akhir rangkaian diagnostik dengan hasil gabungan 16,37 ms. Menonaktifkan MSAA saja memberi rerata 14,35 ms dan p95 21,99 ms. Mengubah skala 3D saja ke 90% memberi rerata 14,35 ms dan p95 21,94 ms. Menyembunyikan bidang kaca atau garis hujan saja tidak mempercepat render secara konsisten. Perubahan ini hanya berlaku di proses uji. Jika ingin mempertahankan kualitas Tinggi, uji skala render dan MSAA lebih dahulu sebelum mengurangi detail cuaca.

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

**Prioritas 14 Desember 2026.** Pemilik memilih pengalaman offline terlebih dahulu. Pengujian toko dan iklan sungguhan di bawah ini ditunda.

Uji layanan melalui lingkungan pengujian toko dan iklan. Bandingkan sesi tanpa jaringan, iklan ditolak, transaksi dibatalkan, konfirmasi ganda dan pembelian dipulihkan. Periksa izin penggunaan aset dan pemulihan save dari build terdahulu.

| Target | Pemeriksaan khusus | Bukti saat ini |
|---|---|---|
| Android | Portrait pertama kali, rotasi layar, sentuhan, latar, suhu | Emulator Android 15 x86-64. Versi awal lulus uji rotasi dan kontrol pada 540×960 dan 960×540. Pembaruan APK debug secara offline mempertahankan slot v1. [Kaca dan wiper](features/atmosphere/testing.md#kaca-lipat) diuji di landscape. Perangkat ARM64 fisik belum diuji |
| iOS | Build Xcode, area aman, rotasi, suspend dan resume | Proyek Xcode dihasilkan di Windows. Kompilasi, signing dan uji perangkat belum dijalankan |
| Windows | Keyboard, mouse, controller, perubahan ukuran jendela | EXE x64 berjalan 300 frame Vulkan pada Intel UHD 750. Uji interaksi dari data PCK memakai editor. Controller fisik belum diuji |
| macOS | Input, skala layar, audio dan akses slot lokal | ZIP aplikasi tersedia tanpa signing atau notarization. Belum dijalankan pada Mac |
| Linux | Renderer, controller, nama berkas dan penyimpanan | ELF x86-64 berjalan di Ubuntu WSL2 selama 300 frame headless dan 300 frame X11 dengan Vulkan llvmpipe. Kode keluar 0. GPU Linux fisik dan controller fisik belum diuji |

**Kriteria rilis.** Catat hasil build aktual untuk tiap platform. Dari instalasi bersih, jalankan New → Save → tutup → Continue secara offline. Layanan yang tidak tersedia tidak menahan menu. Pemain tidak menerima tagihan atau hadiah ganda dari pengulangan callback. Laporkan masalah tersisa dan perangkat yang belum terwakili.
