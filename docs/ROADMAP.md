# Boat Wave — Roadmap pengembangan

**2026-12-13 · Prototipe 0.1.0.** M1 sampai M4 bisa diuji dalam game. M5 masih memerlukan verifikasi perangkat dan integrasi toko. Lihat [arsitektur](ARCHITECTURE.md) dan [catatan uji](../PROGRESS.md). [GDD](GDD.md) · [TDD](TDD.md) · [Panduan seni](ART_DIRECTION.md)

| Tahap | Hasil yang bisa dimainkan | Pertanyaan utama |
|---|---|---|
| M1 | Satu kapal di laut kosong | Apakah sudut datang ombak mengubah cara pemain mengemudi? |
| M2 | Pelayaran panjang dengan perubahan cuaca | Apakah pemain bisa membaca bahaya dan menikmati waktu tenang? |
| M3 | Satu perjalanan lengkap yang dapat dilanjutkan | Apakah pemain bisa bertahan, berkembang dan kembali tanpa jaringan? |
| M4 | Dunia, koleksi dan armada yang lebih beragam | Apakah eksplorasi tetap menarik tanpa misi wajib? |
| M5 | Kandidat rilis di lima platform | Apakah layanan opsional bisa gagal tanpa merusak perjalanan? |

## Prototipe visual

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

Godot 4.8 stable, Windows x64, Vulkan Mobile, Intel UHD 750. Perintah `.\tools\test.ps1 -Graphics -Long` menyatukan pengujian headless dan GPU.

| Pengukuran | Hasil |
|---|---|
| Kesesuaian tinggi air | 6.000 inversi CPU dengan galat maksimum 0,00169 m. Baca balik GPU pada 55.296 titik di tiga rasio layar, empat keadaan laut dan tiga kualitas. Selisih maksimum 0,015 m. |
| Generasi | 320 seed, 72.706 lokasi termasuk 255 pulau dan 1.798 paus, tanpa pelanggaran pemeriksaan posisi. |
| Perjalanan | 144.000 langkah fisika, 9.557,4 m, empat wilayah, enam cuaca, sembilan perpindahan acuan. Memori statis 105,2 hingga 105,6 MiB. |
| Menu, foto dan save | 955 pemeriksaan tombol, 474 pemeriksaan HUD, 401 pemeriksaan pemulihan dan 76 pemeriksaan pickup. 41 pemeriksaan album dan spesies melalui Vulkan. 29 pemeriksaan bermain dan tiga pemeriksaan proses baru. |
| Survival | Dua [pelayaran simulasi](features/survival/testing.md) 40 menit pada seed 5819 mencapai 16,77 km dan 17,45 km. Keduanya memuat kembali slot QA. |
| Layanan opsional | 96 pemeriksaan dengan penyedia simulasi. Sandbox toko sesungguhnya belum terhubung. |

Pengujian isi paket memuat PCK Windows, Linux, macOS dan iOS satu per satu dengan editor Godot 4.8 di Windows serta skrip uji eksternal. Keempat paket lulus 29 pemeriksaan bermain dan tiga pemeriksaan setelah proses baru. Hasil per sistem operasi dicatat terpisah di M5.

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
| Android | Portrait pertama kali, rotasi layar, sentuhan, latar, suhu | APK debug v2/v3. Emulator Android 15 x86-64, 540×960 dan 960×540. New, Survival, Continue, Save, gas sentuh, rotasi, [kamera kemudi](media/android-helm.png) dan pemulihan setelah proses ditutup lolos. Perangkat ARM64 fisik belum diuji |
| iOS | Build Xcode, area aman, rotasi, suspend dan resume | Proyek Xcode dihasilkan di Windows. Kompilasi, signing dan uji perangkat belum dijalankan |
| Windows | Keyboard, mouse, controller, perubahan ukuran jendela | EXE x64 berjalan 300 frame Vulkan pada Intel UHD 750. Uji interaksi dari data PCK memakai editor. Controller fisik belum diuji |
| macOS | Input, skala layar, audio dan akses slot lokal | ZIP aplikasi tersedia tanpa signing atau notarization. Belum dijalankan pada Mac |
| Linux | Renderer, controller, nama berkas dan penyimpanan | ELF x86-64 berjalan di Ubuntu WSL2 selama 300 frame headless dan 300 frame X11 dengan Vulkan llvmpipe. Kode keluar 0. GPU Linux fisik dan controller fisik belum diuji |

**Kriteria rilis.** Catat hasil build aktual untuk tiap platform. Dari instalasi bersih, jalankan New → Save → tutup → Continue secara offline. Layanan yang tidak tersedia tidak menahan menu. Pemain tidak menerima tagihan atau hadiah ganda dari pengulangan callback. Laporkan masalah tersisa dan perangkat yang belum terwakili.
