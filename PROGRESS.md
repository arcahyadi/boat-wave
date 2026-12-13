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
