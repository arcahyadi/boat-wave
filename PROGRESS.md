# Boat Wave — Catatan progres

Buka [panduan proyek](AGENTS.md) dan [roadmap](docs/ROADMAP.md) sebelum melanjutkan. Pekerjaan dilakukan dalam satu sesi. Jangan menyimpan informasi akun di repo ini.

## 2026-12-13 · Persiapan
- Desain awal tersimpan pada commit 8674426. Kode Godot berada di `game/`. Build lokal berada di `builds/`.
- Godot 4.8 stable resmi dan template ekspor yang sesuai telah diunduh dan diverifikasi di mesin ini. Toolchain lokal di `.tools/` dikecualikan dari Git.
- M1 dimulai dari keselarasan model gelombang, lalu fisika lambung dan kamera. Belum ada pengujian perangkat mobile nyata.

## M1 · Fondasi laut dan kapal
- Godot 4.8, Windows, Intel UHD 750, Vulkan Mobile. Uji inversi 6.000 sampel, galat terbesar 0,0017 m. Uji render 12.288 titik, galat terbesar 0,0125 m dari tiga tingkat kualitas.
- Uji daya apung, mesin, kemudi dan ombak dari tiga sudut lulus. Uji scene 3D, shader dan 300 frame headless lulus. Tampilan dari kemudi dan buritan diperiksa.
- Berikutnya sektor dunia, cuaca, encounter, progres, UI sentuh dan build. Belum ada hasil perangkat mobile fisik.

## M2–M4 · Prototipe terpadu
- Generator diuji dua kali dengan 320 seed. 320 peta berbeda, digest identik. Uji ekonomi, pancing, perlindungan slot dan cadangan lulus 27 pemeriksaan. Tata letak lulus pada lima ukuran dan 810 pemeriksaan tombol.
- Tersedia mode Creative dan Survival, armada, perdagangan, cuaca, kamera, input, foto dan radio lokal. Ada 15 sumber audio hasil sintesis. Pengujian integrasi lanjutan masih berlangsung.
- Build percobaan ada di builds/. iOS menghasilkan proyek Xcode saja, dengan variabel BOAT_WAVE_TEAM_ID. Perbaiki deteksi keluaran itu di tools/export.ps1. Android perlu uji ulang setelah pemasangan cmdline-tools untuk SDK lokal.
- Berikutnya telusuri dua resource saat keluar dari headless, uji alur penuh dengan input, optimasi dan tambahkan efek cuaca, validasi Android, monetisasi uji dan dokumentasi. Jangan menyatakan perangkat nyata sudah diuji.

## M2–M5 · Hasil integrasi
- Simulasi headless 144.000 langkah pada 60 Hz melintasi 9.557,4 m, 4 wilayah, 6 cuaca, 9 perpindahan origin. Langkah maksimum 0,136 m. Memori statis 103,9 → 104,5 MiB. Alur dua proses lulus 23 + 3 pemeriksaan. Uji audio Dummy memverifikasi pemutaran dan penghentian loop OGG.
- Sky quad menggantikan pembaruan radiance yang tidak diperlukan. Sebelum efek hujan, median waktu GPU pengukuran Vulkan 1280×720 turun dari 10,26 ke 7,29 ms. Komposisi portrait dan landscape serta efek kaca, hujan dan lampu diperiksa pada Windows.
- APK debug berhasil ditandatangani dan diverifikasi. tools/export.ps1 sekarang memeriksa proyek Xcode saat ekspor iOS. Perlu ekspor ulang semua target setelah perubahan akhir, uji monetisasi tanpa transaksi nyata dan sinkronisasi dokumen.

### 13 Desember 2026 · Buku pelaut dan layanan opsional

- Koleksi menampilkan 31 spesies, ilustrasi, habitat dan rekor. Album PNG perangkat bisa dibuka dari Buku pelaut. Foto paus memberi bonus sekali per ID per perjalanan.
- Adapter layanan opsional nonaktif secara bawaan. Dukungan simulasi untuk iklan sukarela, empat part, cat Surya dan pemulihan kosmetik. Batas satu jam dan nilai bonus berstatus [ASSUMPTION]. Tidak ada SDK, ID toko, iklan atau pembayaran riil yang terpasang.
- Windows x64, Godot 4.8 stable. Headless test_services 13/13, test_game 26/26 lalu 3/3 setelah proses baru, test_ui_layout 950/950. Vulkan Intel UHD 750 test_album 41/41, gambar spesies 490×855 dan 1024×576 diperiksa. Audio Dummy lulus.
- Berikutnya perjelas proses memancing di laut, uji kontrol dan peristiwa, perbarui dokumentasi, lalu ekspor ulang. Perangkat mobile fisik, macOS, iOS dan Linux belum diuji.

## 13 Desember 2026 · Kandidat prototipe 0.1.0

- Gas stik sentuh kini mengikuti gerakan ke atas. Cubit dengan dua jari mengubah zoom. Uji integrasi memeriksa respons mesin dan pelepasan input saat rotasi. Panel kemudi memiliki kompas dan lima jarum, pelampung mengikuti air, paus berenang dan menyembur, ada peringatan puncak ombak, informasi radio, cahaya malam, serta splash buatan proyek.
- Godot 4.8 stable 6b1d9928d, Windows x64, Intel UHD 750 Vulkan. tools/test.ps1 -Graphics -Long lulus. Pemeriksaan CPU 6.000 titik, galat maksimum 0,00169 m. Koreksi skala pembacaan GPU diuji dengan 55.296 titik pada 224×224, 224×392, 392×224, selisih maksimum 0,015 m. Playthrough 29 + 3, album 41, voyage 27, layanan 13, tata letak 950. Kontrol negatif keluar 1 sesuai harapan.
- 144.000 langkah Creative menempuh 9.557,4 m dengan 9 pergantian acuan. Lompatan maksimum 0,136 m, lokasi aktif puncak 45, memori statis 105,2 → 105,6 MiB. Dokumentasi 41 berkas lulus tanpa kesalahan atau peringatan.
- EXE Windows berjalan 300 frame headless tanpa error. Linux ELF, macOS ZIP, Android APK debug dan proyek Xcode diekspor. APK arm64-v8a dan x86_64 terverifikasi v2/v3. AAPT2 mengingatkan alias themed_icon yang tidak dipakai manifest. Ikon adaptif utama punya tiga lapisan. Tidak ada izin internet. Android 15 virtual mulai disiapkan. Belum ada pengujian ponsel, controller fisik, Linux, macOS, iOS ataupun toko produksi.
- Lanjutkan verifikasi interaktif paket, uji emulator Android, pelaporan hasil, dan paket distribusi lokal. Jangan menyertakan SDK, kunci atau biner dalam Git.

## Android 15 virtual

- Emulator Android 15 x86-64 (API 35, WHPX, Vulkan llvmpipe, 540 x 960). APK debug berhasil dipasang saat Wi-Fi emulator mati. Layar awal portrait, New, Survival dan slot 1 diuji dengan sentuhan. [Bukti render Android](docs/media/android-survival.png). Setelah aplikasi masuk latar, berkas voyage-1.json ada. Launcher Quickstep emulator sempat tidak merespons saat boot. Emulator QA ditutup setelah pemeriksaan.
- Berikutnya uji Continue setelah buka ulang, kemudi sentuh, pinch dan landscape. Periksa toast awal yang menutupi tepi tombol pada layar kecil. Perangkat fisik belum diuji. Gunakan AVD BoatWaveQA di .tools/test-android/avd, SDK .tools/android dan paket builds/android/BoatWave.apk. Siapkan paket desktop, verifikasi akhir dan sinkronisasi sumber privat.

## 13 Desember 2026 · Pengujian ulang paket dan koordinasi

- Agy Gemini 4 Neon XHigh menerima tugas review, coding dan perbaikan bug terpisah. Koordinator memeriksa log pembacaan SKILL.md lokal. Ketiga sesi membaca godot-gdscript serta godot-gdscript-headless-testing. Review turut membaca input-systems dan save-systems. Coding serta bug fixes membaca game-ui-ux dan godot-ui-control. Coding juga membaca save-systems.
- Emulator Android 15 memuat slot 1 setelah penutupan proses, gas sentuh mencapai 11,8 knot, Save mencatat jarak 53,29 m. Setelah rotasi 540×960 ke 960×540, kamera kemudi dan pilihan landscape berfungsi. Simpan ketika masuk latar mencatat 57,392 m. Setelah buka ulang dan Continue, hasil satu langkah pertama 57,396 m. Saldo $185, dua part, hari dan seed tetap.
- Windows 4.8 stable menjalankan EXE hasil ekspor dengan Vulkan 1280×720 selama 240 frame tanpa error. Linux x64 di Ubuntu WSL2 keluar 0 setelah 300 frame headless. Tes gameplay eksternal tidak menghasilkan laporan saat dipasang langsung ke EXE. Uji lewat editor Windows dengan --main-pack pada masing-masing PCK Windows, Linux, iOS dan macOS lulus 29 pemeriksaan per paket. Ini belum menguji runtime Apple atau desktop Linux grafis.
- Berikutnya periksa hasil kerja Agy, perbaiki keterbacaan HUD dan pengambilan barang di layar sentuh. Ulangi pengecekan paket sesudah perubahan sumber. Belum ada pengujian di ponsel fisik.

## 13 Desember 2026 · Pengambilan saat melintas

- Agy Neon Extra High menambah opsi Ambil otomatis. Koordinator memeriksa diff dan menguji 72 skenario khusus, 29 pemeriksaan gameplay dan 955 tombol. Godot 4.8 headless di Windows lulus. Gambar pengaturan 540×960 dan 960×540 ditinjau melalui Vulkan.
- Pembaruan APK debug dengan slot 1 lama mempertahankan pengaturan landscape. Emulator Android 15 menunjukkan Ambil otomatis aktif. Slot 2 baru melewati peti pada jarak 46,48 m tanpa ketukan. Saldo $185 → $212, dua → tiga part dan used.start tercatat. Ketika masuk latar, Vulkan llvmpipe mencatat VK_ERROR_SURFACE_LOST_KHR. Aplikasi kembali ke depan dengan PID sama. Verifikasi lanjutan pada perangkat fisik diperlukan.
- Review Agy menemukan kasus batas pada konfirmasi layanan, kegagalan menulis, proteksi pemulihan dan jeda mode foto. Perlu perbaikan dan pengujian ulang. Pekerjaan HUD serta paket ekspor masih terpisah. File uji pickup dapat dijalankan langsung melalui --script res://tests/test_pickup.gd.

## 13 Desember 2026 · Integrasi pengujian kendali dan HUD

- Agy Neon XHigh menambahkan pickup, HUD dan pemulihan ke pengujian bawaan di [tools/test.ps1](tools/test.ps1). Koordinator memeriksa diff dan log pembacaan skill lokal godot-nodes-scenes, godot-gdscript dan godot-gdscript-headless-testing. Setiap uji memakai penyimpanan QA terpisah.
- Sebelum perbaikan, Godot 4.8 stable 6b1d9928d di Windows x64 mengulang dua kegagalan tombol B pada mode foto dan mesin. Pengujian langsung dan skrip utama sama-sama keluar 1 pada 158 dari 160 pemeriksaan pemulihan. Pickup 72/72, HUD 249/249, layanan 36/36 dan 955 pemeriksaan tombol lulus.
- Vulkan Mobile Intel UHD 750 menampilkan kamera buritan, memancing, interaksi paus dan peringatan badai di kemudi. Koordinator meninjau render 390×844, 540×960, 844×390, 960×540 dan 1280×720. Dua slot v1 emulator Android 15 disalin ke folder QA sebelum pembaruan.
- Berikutnya perbaiki kontrol, uji ulang rangkaian lengkap, periksa layanan dan ukur pelayaran Survival. Ekspor dan uji paket dari hasil integrasi.

## 13 Desember 2026 · Tombol B dan pemulihan Android

- Agy Neon XHigh memetakan B ke `ui_cancel` untuk semua controller. Uji salinan tanpa pemetaan gagal mencocokkan aksi. Setelah penghapusan jalur ganda, pengujian langsung lulus 168/168 di headless dan Vulkan pada Windows x64, Godot 4.8 stable. Input sintetis perangkat 0 dan 1 menguji mode foto, jeda dan mesin. Controller fisik belum diuji.
- Koordinator memeriksa penggunaan skill lokal Godot, input-systems, save-systems, godot-ui-control dan godot-export di log Agy. Rangkaian `tools/test.ps1 -Graphics -Long` lulus. Lintasan Creative 144.000 langkah menempuh 9.557,4 m. Maksimum selisih tinggi GPU 0,015 m pada 55.296 titik.
- Lima paket 0.1.0 lolos CRC dan pemeriksaan SHA-256 terpisah. Data PCK Windows, Linux, macOS dan iOS masing-masing lulus 29 pemeriksaan bermain serta 3 pemeriksaan proses baru dengan editor Windows. EXE dan ELF dari paket berjalan 300 frame Vulkan, masing-masing pada Intel UHD 750 dan Ubuntu WSL2 X11 llvmpipe. Uji pengemasan Linux 8/8. Di Windows tujuh lulus dan satu dilewati karena izin symlink.
- APK debug diperbarui di emulator QA Android 15 x86-64 dalam keadaan Wi-Fi dan data seluler mati. SHA-256 dua slot v1 sama sebelum dan sesudah pemasangan. Continue slot 2, Save, Instrumen → Mode foto, Home dan kembali membuka menu jeda dengan PID yang sama. Setelah aplikasi ditutup paksa dan dibuka lagi, saldo $212 dan tiga part tetap ada. Jarak pada penyimpanan latar 62,31 m. Vulkan llvmpipe mencatat `VK_ERROR_SURFACE_LOST_KHR` saat Home.
- Review independen Agy menemukan risiko pada pilihan keluar saat simpan manual gagal, penulisan catatan hadiah, HUD sempit dan pembaruan paket yang terputus. Uji ulang setelah perbaikan. Prosesor grafis ponsel fisik, Apple dan layanan toko asli masih memerlukan verifikasi.

## 13 Desember 2026 · Ketahanan Survival

- Agy Neon XHigh menggunakan skill lokal Godot, save-systems dan physics-tuning untuk menjalankan scene utama pada 60 Hz, mengisolasi slot serta mencatat penghentian dan pemulihan. Koordinator memeriksa implementasi dan mengulang pengukuran pada Godot 4.8 stable headless di Windows x64.
- Uji awal berhenti saat perintah menu belum diproses pada langkah 42.392. Sesudah skrip mengirim input tertunda sebelum memeriksa menu, dua uji seed 5819 masing-masing mencapai 144.000 langkah. Manual lulus 19/19, Ambil otomatis 20/20. Pemeriksaan akhir mencakup muat ulang, posisi kapal, klaim barang dan fase ombak. Lihat [angka dan perintah uji](docs/features/survival/testing.md).
- Kedua lintasan memakai kapal dasar tanpa upgrade. Uji bersama pemain masih diperlukan untuk menilai kenyamanan, tingkat kesulitan dan pilihan belanja.

## 13 Desember 2026 · Paket lokal 0.1.0 setelah review

- Agy Neon XHigh menyelesaikan perbaikan dan review independen. Koordinator memeriksa perubahan dan log pembacaan skill lokal Godot, godot-ui-control, input-systems, save-systems dan godot-export. Tombol B mengikuti konteks. Kegagalan Save manual hanya menawarkan coba ulang dan batal. Saat keluar, game menghentikan simulasi dan menolak input lama. Catatan klaim dan jeda iklan dilindungi saat penulisan profil gagal. HUD menyesuaikan ruang kompas pada layar sempit.
- Windows x64, Godot 4.8 stable 6b1d9928d. [Suite lengkap](tools/test.ps1) dengan `-Graphics -Long` lulus. Pemulihan 401/401, layanan simulasi 96/96, pickup 76/76, HUD 474/474, menu 955/955, album 41/41, permainan 29/29 dan buka ulang 3/3. Uji pemulihan mandiri Vulkan juga lulus 401/401. Koordinator memeriksa render memancing 390×844, badai dari kemudi 960×540 dan buritan 1280×720 pada Intel UHD 750.
- [Ekspor](tools/export.ps1) dan [pengemasan](tools/package_builds.py) menghasilkan lima paket di `builds/packages/`. Verifikasi mencakup CRC, SHA-256, pemulihan setelah gagal mengganti paket dan kelengkapan proyek Xcode. Dari 12 uji pengemasan, 11 lulus di setiap sistem. Windows melewati symlink dan Linux melewati pemeriksaan PowerShell Windows. Masing-masing uji tersebut lulus di sistem lain.
- Keempat PCK akhir lulus 29 + 3 pemeriksaan per platform dengan editor Windows. EXE Windows dan ELF Linux dari ZIP berjalan 300 frame Vulkan dengan kode keluar 0. APK debug bertanda tangan v2/v3 di emulator Android 15 membuka slot 2 lama, menyimpan jarak 66,36 m, saldo $212 dan tiga part. Data seluler emulator dikembalikan ke keadaan awal, lalu emulator ditutup.
- Tersisa uji perangkat fisik, controller, kompilasi dan signing Apple, integrasi toko dan iklan sebenarnya serta uji pemain. Periksa ulang peringatan alias `themed_icon` dari AAPT2 dan `VK_ERROR_SURFACE_LOST_KHR` saat aplikasi masuk latar pada llvmpipe. Sumber dan paket ada di mesin lokal.

## 13 Desember 2026 · Rencana visual

- [Keputusan D-007 dan D-008](docs/GDD.md#decisions) menetapkan Storm Run sebagai acuan visual saja dan kaca lipat pada perahu awal. [Panduan seni](docs/ART_DIRECTION.md#titik-awal-boat-wave) menautkan empat gambar versi lama. [Rencana perbandingan](docs/ROADMAP.md#prototipe-visual) memakai model dan kamera yang sama untuk menilai laut, cahaya dan bahan sebelum menyesuaikan bentuk kapal.
- Agy Neon Extra High menyelesaikan tinjauan baca-saja setelah kuota kembali tersedia. Koordinator memeriksa log pembacaan skill lokal `game-docs`, `camera-systems`, `input-systems`, `godot-ui-control` dan `save-systems`. Hasilnya mencakup status desain, ruang kamera, kontrol saat jeda, fokus tombol dan kompatibilitas slot v1. Pemeriksaan kode mengonfirmasi bahwa pengujian tinggi air melalui GPU membaca warna piksel.
- Pemeriksaan dokumentasi dengan `--strict` lulus pada 41 berkas tanpa galat atau peringatan. `git diff --check` bersih. Tahap ini hanya mengubah dokumen. Belum ada render baru, pengujian game atau pengukuran perangkat untuk desain ini. Tersisa penilaian visual, [kamera](docs/features/boat/testing.md) dan [kaca lipat](docs/features/atmosphere/testing.md) saat prototipe tersedia.

## 14 Desember 2026 · Pembanding visual offline

- Pemilik meminta pengerjaan langsung tanpa subagent dan menunda integrasi toko serta iklan. Pengujian memakai skill lokal Godot dan performance-optimization, waktu simulasi tetap serta direktori slot QA terpisah.
- Versi 0.1.0 pada 875e23a, Godot 4.8 stable 6b1d9928d, editor Windows x64 dengan Vulkan Mobile dan Intel UHD 750. [Skrip pengukuran](tools/visual_check.py) menghasilkan sepuluh gambar dan rekaman 780 frame pada seed 1087. Lokasi lokal `builds/visual/before/`. Dua putaran benchmark 1280×720 pada seed 57001, VSync mati, kualitas Tinggi. Rata-rata waktu frame dari buritan 17,77 ms dan kemudi 13,70 ms. Rata-rata dua p95 masing-masing 30,44 dan 20,84 ms.
- Rekaman baru perlu mengulangi sudut yang sama. Periksa terutama keterbacaan busa di lereng, hujan di kaca, dan perbedaan bahan pada panel. Data perangkat fisik belum tersedia.

## 14 Desember 2026 · Prototipe sinematik dan kaca lipat

- Laut dan langit memakai data periodik buatan proyek. Jejak buritan mengikuti lintasan sebelumnya, buih puncak memakai dua fase lampau. Sampel ombak untuk gaya apung tetap menggunakan gerak gelombang yang sama. Kaca perahu awal, wiper dan bidang tetesan mengikuti engsel yang sama. Simpan posisi tujuan di slot v1. Tombol G dan V, klik stik kiri dan kanan, serta Instrumen memakai aksi yang sama.
- Godot 4.8, Windows x64, Vulkan Mobile Intel UHD 750. Pengujian pertama dengan `tools/test.ps1 -Graphics -Long` lulus termasuk 3.017 pemeriksaan kaca, sembilan pemeriksaan pembukaan ulang dan satu kegagalan yang disengaja. Selisih tinggi maksimum pada 55.296 titik 0,0164 m. Simulasi Survival manual 40 menit lulus 19/19. Pemeriksaan 41 dokumen lulus.
- Perlengkapan enam kelas, pesisir, NPC, palet bioma dan HUD mendapat pembaruan lanjutan. Ulangi suite pada hasil akhir, verifikasi tampilan tambahan, waktu frame dan paket ekspor. Tetap tunda layanan toko dan iklan. Catat pengujian fisik terpisah.

## 14 Desember 2026 · Pratinjau dan paket offline

- Perahu awal dan kapal nelayan kini memakai motor buritan. Empat kelas lain memiliki platform mesin dalam, dengan panel, rak, tangga, atau bantalan sesuai kelas. Jejak memakai kontak haluan dan buritan dari titik apung yang ada. Uji [jejak](game/tests/test_wake.gd) lulus 33 pemeriksaan, termasuk jeda, pergantian kapal dan pemindahan titik acuan. Uji negatif mandiri sengaja menghasilkan satu kegagalan. Angka gaya fisika tidak diubah.
- [Pembanding](tools/compare_visuals.py) memeriksa sepuluh pasangan gambar pada waktu, posisi, kecepatan, arah, resolusi, cuaca dan kualitas yang sama. Perbandingan pertama memakai pengandar Dummy tanpa keluaran suara. Empat video direkam ulang dengan audio aktif. FFmpeg membaca rerata audio antara −24,6 dan −23,5 dB. Galeri lokal `builds/visual/index.html` dan arsip `builds/BoatWave-visual-offline.zip` berisi 45 berkas termasuk peragaan kaca lipat dan pendekatan ke pelabuhan.
- [Pemeriksa paket](tools/check_export_data.py) memverifikasi CRC dan SHA-256 lima arsip. Keempat PCK hasil ekstraksi masing-masing lulus uji bermain 29 + 3 dan kaca 3.017 + 9 di proses Godot 4.8 editor Windows yang terpisah. APK menyertakan tekstur dan audio baru. Uji pengemasan Windows lulus 11 dari 12, satu kasus symlink dilewati.
- Windows x64 960×540 pada Intel UHD 750 dan Linux x86-64 WSL2 Ubuntu 640×360 dengan Vulkan llvmpipe masing-masing menutup proses setelah 300 frame dengan kode 0. Perintah Linux pertama kehilangan argumen melalui shell dan dihentikan, kemudian berhasil melalui WSL dengan parameter langsung. Belum ada hasil fisik Linux, Apple, ponsel atau controller. Verifikasi tambahan mencakup APK di emulator, uji akhir setelah perpindahan acuan dan pengukuran kinerja.

## 14 Desember 2026 · Verifikasi akhir visual offline

- [Hasil per kamera dan kualitas](docs/ROADMAP.md#performa-visual) memakai versi awal 875e23a dan versi lokal. Semua 124 berkas acuan di luar skrip uji cocok dengan commit awal. Dua belas log pengukuran pendek per versi cocok dengan ringkasannya. Karena p95 kemudi Tinggi versi lama bervariasi dari 20,14 sampai 28,59 ms, pengukuran ulang memakai 720 frame per proses dan membalik urutan versi. Posisi akhir kapal, arah, waktu simulasi dan keadaan wiper cocok per skenario.
- Dua puluh empat proses pembanding menghasilkan 17.280 frame. Dua puluh proses tambahan mengukur skala 3D, MSAA, kaca dan hujan. Kode game, setelan pemain dan hasil ekspor tetap sama selama pemeriksaan ini. Laporan lokal `builds/visual/benchmark.html` diuji di Edge pada 1320×935 dan dalam bingkai 390×844. `builds/BoatWave-benchmark.zip` memuat laporan, CSV dan log 44 proses. Data ini mengukur Godot editor pada Windows dengan Intel UHD 750. Uji durasi panjang di perangkat fisik tetap diperlukan.
- Suite akhir Godot 4.8 `tools/test.ps1 -Graphics -Long` lulus. Baca balik GPU pada 110.592 titik menghasilkan selisih maksimum 0,0247 m. Dua uji Survival 40 menit pada seed 5819 melewati tujuh wilayah, enam kondisi cuaca dan tiga pemulihan masing-masing. Manual lulus 19/19 dengan jarak 16.770,4 m dan ambil otomatis lulus 20/20 dengan jarak 17.446,1 m.
- Emulator Android 15 x86-64 dalam mode salinan sementara dengan data seluler dan Wi-Fi mati. Isi slot 2 v1 identik sebelum dan sesudah instalasi pembaruan. Setelah memuat slot dan menaikkan kaca, simpan dan tutup proses. Saat dibuka ulang, kaca tetap tegak dengan wiper mati. Sesudah mengaktifkan wiper dan menyimpan lagi, kedua nilai tercatat aktif. Saldo tetap $212 dan tiga part. Bukti gambar terbaru hanya mencakup landscape 960×540. Tidak ada pengukuran kinerja ponsel fisik atau klaim 60 FPS lintas perangkat.

## 14 Desember 2026 · Paket prarilis v0.1.0

- [GitHub Releases](https://github.com/arcahyadi/boat-wave/releases/tag/v0.1.0) menjadi tempat unduh APK debug, paket Windows dan Linux, aplikasi macOS tanpa tanda tangan, sumber Xcode iOS, galeri visual dan laporan benchmark. Akses mengikuti izin repo privat.
- Pemeriksaan lokal mencakup CRC tujuh arsip, SHA-256 kelima paket ekspor dan tanda tangan APK v2 serta v3. APK memuat pustaka ARM64 dan x86-64. Pengujian HP fisik, kompilasi serta penandatanganan Apple masih tersisa.

## 14 Desember 2026 · Lokalisasi 0.1.1

- Pemilik menguji v0.1.0 di POCO F5 dan menilai hasilnya sesuai harapan. Umpan balik ini tidak menyertakan pengukuran waktu frame atau suhu.
- Instalasi Anti Slop versi 4.1.1 hanya di proyek. Koordinator mencocokkan 27 berkas skill dengan sumber. Gunakan panduan antislop dan antislop-copywriting selama menulis teks.
- Agy Neon Extra High membagi perubahan menurut kepemilikan berkas. Sistem bahasa memakai TranslationServer, pengaturan perangkat dan katalog berdasarkan kunci. Dua bahasa sumber memuat 437 entri masing-masing. Pemeriksaan awal 965 tombol lulus di Godot 4.8. Enam uji pembuat subset font lulus setelah perbaikan font TrueType.
- Tersisa pemeriksaan seluruh bahasa, font, slot lama, paket dan penerbitan prarilis privat.

## 14 Desember 2026 · Prarilis v0.1.1

- Agy Neon Extra High memakai skill lokal Godot, save-systems, antislop dan antislop-copywriting. Koordinator memeriksa catatan skill, hasil review independen, perubahan kode, katalog dan render. Delapan bahasa masing-masing memuat 437 kunci dengan parameter format yang sama. Tiga subset font lulus pemeriksaan. Ikon pada meter menggantikan label tetap. Hasil pancing dan entri jurnal baru mengikuti bahasa aktif.
- Godot 4.8 stable 6b1d9928d, Windows x64, Vulkan Mobile. Suite lengkap dengan Graphics dan Long lulus. Uji bahasa lulus 2.051 pemeriksaan awal dan 20 setelah buka ulang. Kontrol negatif mendeteksi kegagalan yang disengaja. Probe terpisah lulus 65 pemeriksaan hasil pancing dan jurnal. Uji tambahan pada 30 halaman, tujuh ukuran layar dan delapan bahasa lulus 11.592 pemeriksaan tombol.
- Di emulator Android 15 x86-64, daftar satu kolom menyulitkan akses opsi terakhir. Agy mengubahnya menjadi dua kolom. Pada APK final, instalasi di atas v0.1.0 tanpa Wi-Fi atau data seluler mempertahankan berkas slot 2 v1 tanpa perubahan. Bahasa Korea bisa dipilih lewat sentuhan di 960×540 dan bertahan sesudah proses ditutup. Slot lama terbuka dengan saldo $212 dan tiga part. Kedua APK menggunakan sertifikat yang sama.
- Pemeriksaan ekspor memverifikasi CRC dan SHA-256 lima paket, katalog serta font di APK, dan pengujian bahasa setiap PCK di editor Windows. Pengemasan Windows lulus 11 uji dengan satu kasus symlink dilewati. Tujuh uji subset font lulus. Build Android masih debug. Uji HP fisik untuk pembaruan ini, validasi penutur asli, pengujian langsung macOS dan iOS serta penandatanganan Apple masih tersisa.

## 15 Desember 2026 · Checkpoint lokal v0.1.2

- Pada v0.1.1, perintah Back menutup aplikasi di emulator Android 15. Simulasi geseran tepi dengan ADB hanya memutar kamera. Proyek kini menonaktifkan keluar otomatis saat Back dan membuka jeda saat berlayar. Notifikasi benturan memakai selisih persentase lambung yang tampil. HUD sentuh menampilkan tombol radio dan nama stasiun di samping stik.
- Agy Neon Extra High memakai skill lokal Godot, input-systems dan game-ui-ux untuk perubahan dan tes. Koordinator memeriksa log skill, diff dan enam render. Tes awal Godot 4.8 headless lulus 64 pemeriksaan perjalanan dan 426 pemeriksaan pemulihan. Bukti lokal ada di `.tools/qa/helm12/`.
- Pemilik meminta berhenti dan menyimpan pekerjaan. Review independen terhenti. Saat dilanjutkan, tuntaskan review, uji HUD dan suite lengkap, lalu verifikasi Back, radio, pembaruan APK dan paket sebelum push serta prarilis privat v0.1.2 yang sudah disetujui.

## 29 Desember 2026 · Review dan integrasi v0.1.2

- GitHub menunjukkan repo sudah publik. Pemilik menyetujui push dan prarilis publik di repo yang sama. Versi Android memakai kode 3. Format slot tetap v1.
- Koordinator memeriksa diff dan log pembacaan skill Agy Neon Extra High. Review independen memakai skill lokal Godot, input-systems dan game-ui-ux untuk memeriksa alur Kembali, pembulatan kerusakan dan area sentuh. Agy memperbaiki dua temuan dengan panduan Godot dan antislop-code. Kredit membaca versi proyek dan kit tetap tersimpan jika lambung dan mesin sama-sama tampil 100%.
- Sebelum dua koreksi terakhir, suite Godot 4.8 stable 6b1d9928d di Windows x64 lulus dengan Graphics dan Long. Pelayaran 144.000 langkah mencapai 9.557,4 m. Uji GPU tiga ukuran, album, bahasa, pemuatan ulang dan kontrol negatif lulus. Koordinator memeriksa render buritan dan kemudi di Vulkan Mobile pada Intel UHD 750.
- Sesudah koreksi, uji ulang perjalanan lulus 80 pemeriksaan, termasuk kit kedua, HUD 639, pemulihan 426 dan tata letak 965. Render Kredit menunjukkan 0.1.2. Pengemasan Python lulus 11 uji dengan satu kasus symlink dilewati. Tujuh uji subset dan pemeriksaan tiga font CJK lulus. Tersisa uji APK offline, verifikasi ekspor akhir dan penerbitan.

## 29 Desember 2026 · Kandidat prarilis publik v0.1.2

- Emulator Android 15 x86-64 offline dengan navigasi gestur aktif. Setelah bilah navigasi muncul, swipe dari tepi kanan ke kiri menutup v0.1.1. Dengan langkah sama di v0.1.2, [menu jeda](docs/media/android-pause.png) muncul di 960×540 dan 540×960 tanpa mengganti proses. Gestur berikutnya melanjutkan pelayaran. Tombol Back juga menjeda dan melanjutkan.
- Kedua APK memakai sertifikat yang sama. SHA-256 slot 2 v1 sama sebelum dan setelah pemasangan pembaruan. Saldo $212 dan tiga part tetap ada. Ketukan di samping stik membuka daftar siaran. Setelah memilih Wave FM, stik tetap bisa menambah kecepatan. Pada portrait berbahasa Indonesia, tombol [Ombak FM](docs/media/android-radio.png) membuka daftar yang sama.
- Ekspor ulang lima platform setelah koreksi lulus pemeriksaan CRC dan SHA-256. Editor Godot di Windows menjalankan uji perjalanan, kaca dan bahasa pada keempat PCK sebelum dan sesudah muat ulang. Pemeriksaan APK mencakup katalog, font dan aset. APK masih debug, macOS belum ditandatangani dan iOS berupa proyek Xcode. Uji di POCO F5 dan pengujian langsung platform Apple masih tersisa. Langkah penerbitan mencakup verifikasi checksum unggahan dan pengunduhan APK publik.

## 29 Desember 2026 · Analisis awal v0.1.3

Versi yang diuji adalah v0.1.2 di commit `1553a32`, Godot 4.8 stable 6b1d9928d, Windows x64, headless. Tidak ada perubahan gameplay. Bukti sementara di `.tools/qa/analysis013-*`. Uji HUD 639, tata letak 965, pemulihan 426, perjalanan 80 dan pengambilan barang 76 lulus. Uji ini belum mengukur kenyamanan pada layar sentuh.

### Dua perjalanan Survival offline

Jalankan [test_survival_run.gd](game/tests/test_survival_run.gd) dengan `--fixed-fps 60`, lalu `-- --long --auto-pickup --seed=1087` dan ulangi dengan seed 5819. Masing-masing 144.000 langkah aktif, perahu standar tanpa upgrade, slot QA terisolasi. Bot mengemudi, mengambil barang dan mengelola bekal. Waktu jeda menu tidak dihitung. Kedua proses lulus 20 pemeriksaan masing-masing.

| Seed | Jarak | Dua part tambahan | Saldo mencapai $580 | Istirahat bot | Tenggelam | Ransum / botol / kit tersisa |
|---|---:|---:|---:|---:|---:|---:|
| 1087 | 17,32 km | 21,5 dtk | 8 mnt 42 dtk | 3 kali, 152,6 dtk | 1 | 23 / 24 / 1 |
| 5819 | 17,45 km | 21,5 dtk | 7 mnt 9 dtk | 2 kali, 92,2 dtk | 3 | 23 / 25 / 0 |

Kedua rute melewati bagian awal yang sama. Tidak ada mesin berhenti akibat BBM habis. Bot makan dan minum pada 35%, lebih awal daripada peringatan HUD di bawah 24%. Bot juga memilih beristirahat. Hasil ini belum menunjukkan seberapa sering pemain sungguhan akan berhenti. Saldo awal $185 dan dua part memungkinkan upgrade langsung. Percobaan terpisah berhasil memasang autopilot seharga $320 dengan dua part tanpa mengurangi saldo. Durasi hingga pemain menemukan dan memakai Bengkel masih perlu diukur.

### Temuan yang bisa diulang

1. Dalam uji terisolasi di Laut Kutub dengan cuaca cerah, perahu diam dan bekal penuh, suhu di bawah 34 °C memicu kerusakan setelah 95,4 detik. Pada detik ke-120 lambung tersisa 94,58% tanpa peringatan suhu. Dengan pemanas, lambung tetap 100%. Lihat [aturan Survival](game/sim/voyage.gd#L529) dan [peringatan](game/ui/hud.gd#L200).
2. Saat autopilot aktif lalu BBM habis, mesin mati tetapi label PILOT bertahan. Pada air masuk 26%, pesan kuras air menutupi peringatan mesin. Energi rendah, lapar dan haus menghasilkan teks yang sama.
3. Di Persediaan, Kuras air pada kapal kering menurunkan energi dari 100 menjadi 92. Fungsi pengambilan drum menandai drum terpakai saat tangki masih 100/100. Lihat [inventaris dan pengambilan](game/sim/voyage.gd#L353).
4. Agy Neon Extra High meninjau keterbacaan, pemicu sentuh dan susunan HUD dengan game-interface-audit, input-systems dan godot-ui-control lokal. Koordinator memeriksa log pembacaan dan kode. Ikon roda gigi membuka Pengaturan di judul dan Bengkel saat berlayar. Sentuhan pada panel kecepatan langsung membuka Instrumen sebelum geseran dikenali. Frekuensi salah sentuh belum diketahui.

### Usulan untuk diuji sebelum mengubah ekonomi

Utamakan status bahaya dan tindakan yang menghabiskan sumber daya tanpa manfaat. Pertahankan angka ekonomi selama pengujian pertama. [ASSUMPTION] Amati 3–5 pemain baru selama 10 menit awal tanpa arahan, lalu uji Survival 30–60 menit di POCO F5 tanpa jaringan. Catat waktu menemukan Bengkel, pilihan upgrade, alasan berhenti dan pemahaman penyebab kerusakan. Periksa Back, rotasi, radio, perpindahan kamera, serta simpan dan lanjutkan. Bandingkan waktu frame, suhu dan baterai pada awal dan akhir di preset dan kecerahan sama. Belum ada pengujian fisik, perubahan desain yang disetujui, atau build baru untuk tahap ini.

## 29 Desember 2026 · Jeda v0.1.3 prioritas A

Pemilik meminta berhenti. Perubahan lokal di 16 berkas game belum di-commit atau diterbitkan. Agy Neon Extra High membaca skill lokal dan mengerjakan simulasi, HUD, delapan bahasa dan tes. Sesi HUD dan tes selesai. Sesi simulasi dihentikan setelah menulis berkas, sebelum laporan akhir. Log dan ID sesi berada di `.tools/qa/a013-{sim,hud,tests}.ndjson`. Salinan perubahan di `.tools/qa/a013-pause.patch`.

Uji negatif dengan tes baru terhadap salinan v0.1.2 (1553a32), Windows x64 Godot 4.8 headless, menemukan 20 kegagalan HUD, 18 pickup dan 18 voyage. Hasil ini hanya untuk salinan lama. Belum ada hasil verifikasi perbaikan pada kode baru.

Saat lanjut, periksa diff dan minta review independen Agy Neon xhigh. Periksa ambang dingin [ASSUMPTION] 35 °C sebelum kerusakan di bawah 34 °C, peringatan bersamaan, status mesin dan pilot, kuras air dan drum saat indikator 100%. Cek font subset, uji ulang tiga suite, integrasi, delapan bahasa, save lama dan tampilan kedua kamera di portrait, landscape dan desktop. Sinkronkan dokumen Survival sesudah pengujian. Belum ada build baru.

## 29 Desember 2026 · Review dan pengujian prioritas A v0.1.3

Perubahan lokal di atas v0.1.2 (`1553a32`). Agy Neon Extra High (`gemini-4-neon-xhigh`, effort `xhigh`) mengerjakan perbaikan dan tes. Sesi terpisah meninjau kode. Koordinator memeriksa diff, log pembacaan skill lokal dan menjalankan pengujian di Windows x64 dengan Godot 4.8 stable 6b1d9928d. Bukti lokal ada di `.tools/qa/a013-*`.

- Review awal mengonfirmasi dua kegagalan HUD. Saat air masuk, pesan gabungan kehilangan petunjuk untuk mengatasi mesin mogok. Kini kedua pesan tampil utuh bila muat, dengan prioritas pada penyebab mesin mogok di layar sempit.
- Peringatan suhu kini mengikuti paparan dingin di simulasi. Ketuk saat butuh pemanas untuk membuka Bengkel. Anjuran pemanas hilang setelah pemasangan atau setelah keluar dari Laut Kutub. [ASSUMPTION] Peringatan dini di bawah 35 °C. Kerusakan tetap mulai di bawah 34 °C. Lihat [hasil uji suhu](docs/features/survival/testing.md#prioritas-a-untuk-013).
- Kuras air tidak menghabiskan stamina saat kering. Sedikit air terlihat sebagai 1% di Persediaan. Drum BBM tetap tersedia saat indikator menunjukkan 100%. Pemain tetap bisa mengambil peti di dekatnya.
- BBM habis atau mesin rusak total menghentikan autopilot. Tombol mesin dan autopilot terkunci sampai masalah teratasi. Uji salinan slot v1 dari v0.1.2 berhasil memuat ulang progres, mengisi BBM dari drum, menyalakan autopilot dan menyimpan lagi. Format slot tetap.
- Headless pada revisi perbaikan lulus 117 pemeriksaan perjalanan, 125 pengambilan dan kontrol, serta 718 HUD. Uji tambahan membandingkan 512 kombinasi dari delapan bahasa, empat ukuran layar, dua pilihan kamera dan delapan kondisi. Kegagalan turun dari 128 ke nol. Ketiga subset font CJK dibuat ulang dan lulus pemeriksaan karakter serta tujuh tes alat font.
- Koordinator memeriksa enam tangkapan layar dari kamera buritan dan kemudi di 540×960, 960×540 dan 1280×720. Ini simulasi layar desktop dengan Godot, belum diuji di HP fisik.

### Hasil integrasi

Review ulang Agy menutup empat temuan. Koordinator memeriksa bahwa diff kode dan katalog tetap sama dengan yang ditinjau. Di luar suite utama, 128 kombinasi HUD tambahan di 320×568 dengan ruang terpotong dan radar aktif lulus, termasuk bahasa Spanyol dan Portugis Brasil. Sepuluh uji simulasi dengan dan tanpa pemanas memastikan suhu 33,999 °C memicu kerusakan, sedangkan 34 °C, 34,001 °C, 34,9 °C dan 35 °C aman bila kebutuhan lain terpenuhi.

Seluruh 30 tahap `tools/test.ps1 -Graphics -Long` lulus pada kode terakhir, termasuk kontrol negatif, lintasan 144.000 langkah, pemulihan slot dan GPU. Log lokal ada di `.tools/qa/a013-final-all.log` dan `.tools/qa/run-20261229-061327-282/`. Pengecekan dokumen ketat lulus 41 berkas.

| Seed Survival, 40 menit per rute dengan Ambil otomatis | Jarak | Barang | Kuras | Tenggelam | Pemeriksaan |
|---|---:|---:|---:|---:|---:|
| 1087 | 17,32 km | 48 | 1 | 1 | 20/20 |
| 5819 | 15,88 km | 46 | 13 | 1 | 20/20 |

Pada seed 5819, perbandingan 105.000 langkah dengan v0.1.2 menunjukkan perbedaan pertama di langkah 95.428. Drum `0:-90` langsung terpakai di versi lama saat BBM 99,653% (indikator 100%). Versi baru menyisakannya. Bot mulai mengubah kemudi di langkah 95.431 dan mengambil drum di langkah 95.575 saat BBM turun ke 99,499%. Jalur, benturan dan waktu tenggelam lalu berbeda. Dua rute bot belum cukup untuk menyimpulkan perubahan kesulitan bagi pemain.

Tahap A selesai untuk lingkup review dan pengujian lokal. Belum ada APK baru atau uji perangkat fisik. Prioritas B dan seterusnya belum dikerjakan dalam tahap ini.

## 29 Desember 2026 · Prioritas B v0.1.3

HUD menampilkan [kebutuhan dan penyebab kerusakan](docs/features/survival/design.md#peringatan-di-laut), kunci pas untuk Bengkel, serta saldo dan level di bawah kompas dalam portrait. Ketuk saldo untuk membuka jurnal. Hantaman ombak dan benturan objek punya pesan tersendiri dalam delapan bahasa. Konfirmasi upgrade menampilkan nama dan tingkat. Jurnal tetap bertanggal. Ambang kemunculan indikator masih [ASSUMPTION].

Agy Neon Extra High mengerjakan kode, tes dan review independen. Koordinator memeriksa pembacaan skill lokal, diff dan integrasi. Review menemukan peringatan yang hilang ketika ruang vertikal hanya 510 unit dan panel pancing yang menindih saldo pada 400 unit. Sebelum perbaikan, sembilan pemeriksaan baru gagal, termasuk pembulatan di batas indikator.

- Godot 4.8 stable di Windows x64. Setelah perbaikan, 821 pemeriksaan HUD, 168 pemeriksaan layar pendek dan 216 pemeriksaan tambahan pada layar sempit lulus. Matriks 8 bahasa × 8 ukuran × 2 kamera × 8 kondisi lulus 1.024 skenario. Uji 14 peningkatan, 4 cara atau hasil pembayaran, 3 ukuran dan 8 bahasa lulus 1.344 skenario. Bukti lokal di `.tools/qa/b013-*`.
- Android 15 x86_64, emulator BoatWaveQA tanpa jaringan. Pasang v0.1.2 lalu APK debug lokal. Uji di salinan slot 3, pertahankan slot 2. Di landscape 960×540, beli mesin tingkat 1 dengan dua part dan simpan. Setelah memasang ulang APK terakhir, hash kedua slot tetap sama. Lanjutkan di portrait 540×960, periksa kamera buritan dan kemudi, buka jurnal dari saldo dan Bengkel dari ikon kunci pas. Mesin tetap tingkat 1, tersisa satu part.
- Versi ekspor masih 0.1.2 untuk pengujian lokal. Belum ada rilis, uji fisik POCO F5 atau pengerjaan prioritas C.

Verifikasi akhir koordinator. Seluruh 30 tahap `tools/test.ps1 -Graphics -Long` lulus, termasuk lintasan panjang dan tiga uji GPU. Pemeriksaan 41 dokumen, tiga font dan `git diff --check` lulus. Kenari DeepSeek 4.1 Flash 1214 MAX meninjau HUD secara baca saja menggunakan empat skill proyek. Tiga dugaan regresi tidak terulang dalam skenario uji. Pada tinggi 510 hanya satu peringatan muat saat memancing, ombak didahulukan. Pada tinggi 400 panel pancing dan saldo tidak tumpang tindih. Angka 0,71 pada posisi teks adalah proporsi tinggi panel. Uji tambahan layar pendek dan sempit lulus 168 dan 216 pemeriksaan.

## 29 Desember 2026 · Prioritas C v0.1.3

[Kontrol sentuh](docs/features/boat/design.md#kontrol-sentuh) membedakan ketukan, geseran dan zoom pada kompas, panel kecepatan, saldo dan pancing saat menunggu. Tarikan saat ikan menyambar tetap merespons saat jari menyentuh layar. Area netral stik menjaga autopilot dan aktivitas memancing dari gerakan kecil. Tidak ada perubahan fisika kapal, ekonomi atau format slot.

Dikerjakan langsung oleh Codex sesuai arahan pemilik. Skill lokal input-systems dan camera-systems dipakai untuk memisahkan kendali stik dari gestur kamera. godot-ui-control, godot-gdscript dan godot-gdscript-headless-testing dipakai untuk melacak pembatalan input dan menguji adegan utama. godot-export dan game-docs dipakai untuk memeriksa APK debug dan memperbarui dokumentasi. Bukti lokal di `.tools/qa/c013-*`.

- Windows x64, Godot 4.8 stable 6b1d9928d. Sebelum perbaikan, 31 pemeriksaan gagal pada uji awal. Sesudah perbaikan dan penambahan kasus, [test_hud.gd](game/tests/test_hud.gd) lulus 864 pemeriksaan. Seluruh 30 tahap `tools/test.ps1 -Graphics` lulus, termasuk lintasan standar, tes kontrol negatif, pemulihan, muat ulang dan GPU. Verifikasi tambahan 4 panel × 8 ukuran × 8 bahasa × 2 kamera lulus 2.784 pemeriksaan dalam 512 skenario.
- Desktop 1280×720, Vulkan Mobile, Intel UHD 750. Dua pemeriksaan mouse gagal ketika uji GPU lain membuka jendela bersamaan. Dua pengulangan terpisah lulus masing-masing 112 pemeriksaan. Simulasi kehilangan fokus di tengah gerakan mengonfirmasi bahwa klik dan geseran yang tertunda dibatalkan. Penyebab persis kedua kegagalan awal tidak terekam.
- Emulator Android 15 x86_64 BoatWaveQA tanpa jaringan, APK debug lokal masih memakai nomor 0.1.2. Salinan slot 3 diberi autopilot untuk uji, sidik slot 2 tetap sama. Periksa gestur dengan ADB pada 540×960 dan 960×540. Dalam portrait, geseran 8 piksel dari pusat stik mempertahankan autopilot dan pancing, sedangkan 63 piksel mengambil alih kemudi. Geser panel ketika menunggu ikan, rotasi layar, radio, Kembali, simpan dan lanjutkan berfungsi. Android dapat mengambil alih geseran dari tepi atas untuk menampilkan bilah sistem.
- Belum ada uji fisik POCO F5. Toleransi gerak dan area netral masih [ASSUMPTION]. Tahap D, commit dan publikasi belum dilakukan.
