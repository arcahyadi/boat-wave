# Boat Wave

Game pelayaran 3D untuk satu pemain. Jelajahi laut tanpa batas, baca arah ombak, kumpulkan part dan tangkap ikan. Seluruh permainan inti berjalan offline.

**[Unduh APK Android v0.1.2](https://github.com/arcahyadi/boat-wave/releases/download/v0.1.2/BoatWave-0.1.2-android-debug.apk)** · [Paket semua platform](https://github.com/arcahyadi/boat-wave/releases/tag/v0.1.2) · [Galeri dan benchmark v0.1.0](https://github.com/arcahyadi/boat-wave/releases/tag/v0.1.0)

Di Android, buka APK debug dan pilih **Instal**. Kalau Boat Wave sudah terpasang, pilih **Perbarui** tanpa menghapus aplikasi agar perjalanan tetap tersimpan. Paket mendukung ARM64 dan x86-64. Untuk mencoba pelayaran tanpa kebutuhan Survival, pilih **Pelayaran baru → Creative** dan gunakan slot kosong. Paket iOS berupa proyek Xcode yang memerlukan Mac dan penandatanganan.

![Judul Boat Wave dengan kapal motor saat matahari terbenam](docs/media/title.png)

## Ganti bahasa

Ketuk ikon roda gigi lalu pilih **Pengaturan → Bahasa**. Jika tampilan awal berbahasa Inggris, pilih **Settings → Language**. Pemain bisa mengikuti bahasa perangkat atau memilih Bahasa Indonesia, English, Bahasa Melayu, Português (Brasil), Español, 日本語, 简体中文, atau 한국어. Bahasa berubah langsung, termasuk saat perjalanan dijeda.

Pilihan ini berlaku untuk semua slot pada perangkat yang sama. Entri jurnal lama tetap ditampilkan dalam bahasa saat dicatat.

![Pemilih bahasa di Android](docs/media/language-android.png)

## Mainkan dari sumber

1. Gunakan editor Godot **4.8 stable** standar. Buka `game/project.godot` dan tunggu impor awal selesai.
2. Tekan F5. Pilih **Pelayaran baru → Survival** atau **Pelayaran baru → Creative** lalu pilih slot kosong.
3. Majukan kapal ke peti berbendera di depan haluan. Tekan **E** saat tanda ambil muncul. Di mobile, peti dan part otomatis diambil bila kapal melintas dalam radius 5 m. Pilihan ini bisa diubah lewat **Pengaturan → Ambil otomatis**. Buka **Bengkel kapal** untuk memakai part.
4. Untuk memancing, perlambat hingga di bawah 5 knot. Tekan **F** untuk melempar umpan, lalu **F** lagi saat jarum menyentuh bidang emas. Buka **Buku pelaut** untuk melihat koleksi.

Di **Survival**, jaga BBM, bekal, suhu, mesin dan lambung. Perbaiki atau kuras air melalui Persediaan. Saat tenggelam, kapal pulih di titik yang sama dengan penalti kecil pada saldo dan part. Di **Creative**, buka menu **Atur lautan** untuk mengganti waktu, mencoba badai, membuat ombak besar atau memunculkan paus dan pulau. Kedua mode berlangsung tanpa batas.

![Pertemuan dengan paus, kapal nelayan dan pulau bermenara di mode Creative](docs/media/wildlife.png)

## Kendali

| Aksi | Keyboard dan mouse | Controller |
|---|---|---|
| Gas, mundur dan belok | W A S D atau panah | Stik kiri |
| Tengok dan zoom | Tahan klik kanan lalu geser, gulir untuk zoom | Stik kanan, RB ganti kamera |
| Pindah buritan atau kemudi | C | RB |
| Ambil barang, berinteraksi, ambil foto | E | A |
| Memancing | F | X |
| Mesin, lampu dan klakson | X, L, H | B, atas, bawah |
| Kaca lipat perahu awal dan wiper | G, V | Tekan stik kiri, tekan stik kanan |
| Bengkel, jurnal dan radio | U, J, R | Y, LB, kiri |
| Autopilot | T setelah upgrade | Kanan |
| Mode foto dan sembunyikan HUD | P, Tab | Back, menu |
| Kembali dari menu atau keluar dari mode foto | Esc | B |
| Jeda dan simpan | Esc, F5 | Start lalu Save |

Di layar sentuh, arahkan stik ke atas untuk maju. Geser laut untuk menengok, cubit untuk zoom dan ketuk tombol aksi saat mendekat. Ketuk ikon radio atau nama stasiun di sebelah kanan stik untuk memilih siaran. Saat berlayar di Android, gunakan **Kembali** untuk menjeda permainan. Gunakan **Kembali** sekali lagi untuk melanjutkan.

Orientasi awal mobile adalah portrait. Pilih landscape atau sensor di Pengaturan. Gunakan **Lanjutkan** untuk meneruskan satu dari tiga slot lokal. Foto bisa dilihat di **Buku pelaut → Foto pelayaran**.

Lihat [radio di kanan stik](docs/media/android-radio.png) dan [menu jeda setelah gestur Kembali](docs/media/android-pause.png) pada Android 15.

<p align="center">
  <img src="docs/media/fishing.png" alt="Menarik kail di portrait" width="30%">
  <img src="docs/media/collection.png" alt="Ilustrasi dan rekor tangkapan" width="30%">
  <img src="docs/media/storm.png" alt="Peringatan jarak puncak ombak" width="30%">
</p>

![Kamera kemudi dengan instrumen, kompas dan peta](docs/media/helm.png)

Pemeriksaan APK Android 15 menggunakan emulator virtual mencakup [awal Survival dalam portrait](docs/media/android-survival.png) dan [kamera kemudi dalam landscape](docs/media/android-helm.png).

## Pengujian dan ekspor

Jalankan dari akar proyek di PowerShell. Sesuaikan argumen `-Godot` dengan nama executable atau jalur editor lokal. Versi bawaan mencari editor portable dalam `.tools/godot/`. Direktori itu tidak masuk Git.

```powershell
python ./.agents/skills/game-docs/scripts/check_docs.py docs --strict
./tools/test.ps1 -Godot godot -Graphics -Long
./tools/export.ps1 -Godot godot -Target Windows,Linux,macOS,Android,iOS
python tools/package_builds.py
```

Gunakan Python 3 untuk pemeriksaan dokumen, template ekspor 4.8 stable dan SDK yang sesuai target. Aset yang diperlukan sudah ada di repo. Skrip pembuat ulang tekstur dan suara bersifat opsional. Opsi `-Graphics` memerlukan layar dan GPU. Opsi `-Long` menempuh satu siklus hari penuh. Log uji terpisah dari perjalanan pemain.

Hasil ekspor lokal ada di `builds/`. Biarkan PCK berdampingan dengan executable Windows atau Linux. macOS menghasilkan ZIP tanpa notarization, Android menghasilkan APK debug, dan iOS menghasilkan proyek Xcode yang memerlukan team ID dan penandatanganan di Mac. Periksa [status per platform](docs/ROADMAP.md) sebelum distribusi.

Setelah kelima ekspor selesai, [skrip pengemasan](tools/package_builds.py) menyiapkan lima paket di `builds/packages/` beserta `SHA256SUMS.txt`. Jalankan `python -m unittest discover -s tools -p test_package_builds.py` untuk memeriksa pengemasan dengan data uji sementara.

## Pemeriksaan bahasa

Setiap [katalog bahasa](game/i18n) menyimpan teks berdasarkan kunci yang sama. Pertahankan urutan parameter seperti `%d` atau `%s` saat menerjemahkan. Jika ada karakter baru dalam terjemahan Jepang, Mandarin Sederhana atau Korea, gunakan [pembuat subset font](tools/subset_languages.py) dengan Python dan fontTools. Jalankan `python tools/subset_languages.py --download` untuk menyiapkan sumber font di mesin baru, kemudian `python tools/subset_languages.py --check` untuk mengecek cakupan. Pemain tidak perlu mengunduh font.

Uji bahasa ada di [rangkaian uji](tools/test.ps1). Setelah pengemasan, jalankan `python tools/check_export_data.py` untuk memeriksa lima paket.

## Status prototipe 0.1.1

Toko dan iklan opsional disiapkan melalui adapter yang diuji dengan penyedia simulasi. Tanpa penyedia, penawaran disembunyikan. Seluruh kapal, warna dan upgrade dapat diperoleh lewat permainan. Harga, bonus, konsumsi dan peluang masih dalam pengujian.

- [Desain dan keputusan](docs/GDD.md)
- [Arsitektur](docs/ARCHITECTURE.md) dan [rancangan teknis](docs/TDD.md)
- [Asal aset serta lisensi](docs/ART_DIRECTION.md#asal-aset-prototipe)
- [Hasil uji dan pekerjaan tersisa](PROGRESS.md)
