# Boat Wave — Technical Design Document

**Rancangan dan hasil prototipe 0.1.0 · 2026-12-13** · [GDD](GDD.md) · [Roadmap](ROADMAP.md) · [Panduan seni](ART_DIRECTION.md)

[Arsitektur aktual](ARCHITECTURE.md) menjelaskan komponen yang berjalan, penyimpanan dan cara uji. Prototipe memakai Godot 4.8 stable, GDScript, Jolt 3D dan renderer Mobile. Bagian rancangan berikut mempertahankan usulan dan target awal. [Roadmap](ROADMAP.md) mencatat bukti dan keterbatasan masing-masing platform.

## Perbedaan dari usulan awal

- Model dibuat lewat mesh prosedural. Laut menggunakan enam gelombang Gerstner, satu amplop ombak langka dan satu kisi rapat di dekat kapal. CPU menghitung tinggi dan laju vertikal, shader menghitung normal. Kamera mengikuti kapal maupun kemudi.
- Skema JSON v1 menyimpan pose pemulihan dan penghitung tenggelam dalam snapshot yang sama. Slot terpisah dari preferensi, foto dan hak kosmetik. Pemulihan versi v1 dari cadangan serta penolakan versi lebih tinggi sudah diuji. Belum ada migrasi dari skema produksi sebelumnya.
- Radio memutar loop OGG dan menampilkan buletin teks lokal. Volume suara luar turun dari kemudi. Penyesuaian frekuensi tinggi serta pengukuran akustik perangkat masih usulan.
- Layanan komersial memiliki adapter dan penyedia uji. Semua ekspor saat ini berjalan offline tanpa SDK transaksi atau iklan.

## Batas prototipe

Mulai dengan GDScript, renderer Mobile, satu perahu motor, satu permukaan laut, cahaya sederhana dan kamera. Catat versi editor dan export template yang sama saat membuat build pertama. Gunakan grafik sederhana sampai keselarasan air, fisika dan kamera terbukti. Jangan jadikan shader FFT atau layanan jaringan dependensi prototipe.

## Tanggung jawab komponen

| Komponen usulan | Memiliki | Memberikan kepada komponen lain |
|---|---|---|
| Session | Slot aktif, mode, jam simulasi dan status jeda | Waktu tunggal untuk simulasi dan tampilan |
| World | Seed, sektor, cuaca dan kejadian aktif | Koordinat logis, angin, arus, parameter gelombang dan objek terdekat |
| Ocean | Fungsi permukaan dan parameter material | Sampel permukaan untuk kapal dan gambar laut |
| Boat | Benda fisik, mesin, kemudi, muatan dan kondisi | Posisi, gerak, kerusakan dan posisi kamera kemudi |
| Input dan kamera | Aksi pemain, jarak kamera dan orientasi | Perintah kemudi dan sudut pandang |
| Voyage | Inventaris, ekonomi, koleksi, XP dan aturan mode | Perubahan progres yang sudah disahkan untuk HUD dan penyimpanan |
| Save | Snapshot, versi skema dan pemulihan berkas | Data slot yang valid atau kesalahan yang bisa ditangani |

Pada setiap langkah fisika, baca aksi, majukan jam bila tidak dijeda, perbarui dunia, ambil sampel air, terapkan gaya, lalu proses akibat gameplay satu kali. Kamera dan HUD mengikuti hasilnya. Kecepatan render tidak menentukan laju lapar, peluang encounter, XP atau jumlah gaya per detik.

## Permukaan air

1. Gunakan meter, detik dan sumbu Y ke atas. Posisi laut memakai bidang XZ. Simpan parameter gelombang dalam satu daftar berisi arah, amplitudo, panjang, kecepatan fase, kecuraman dan fase awal.
2. Mulai dengan gelombang sinus vertikal tunggal. Tambah beberapa gelombang Gerstner setelah pengukuran dasar lolos. CPU dan shader membaca parameter serta waktu simulasi yang sama, termasuk saat jeda. Jangan memakai jam shader bebas untuk ombak yang memengaruhi kapal.
3. Sampel pada posisi horizontal dunia menghasilkan ketinggian, normal dan kecepatan air. Ketika Gerstner menggeser vertex secara horizontal, cari koordinat asal dengan membalik perpindahan XZ secara iteratif. Batasi kecuraman dan tandai wilayah yang gagal konvergen pada tampilan debug.
4. Terapkan amplop ombak raksasa di kedua jalur. Sinkronkan pusat, arah rambat dan waktu kejadian. Gelombang besar tetap sama di setiap kualitas. Detail normal, kilau, buih dan partikel bebas dikurangi.
5. Gambar kisi dekat yang rapat dan kisi jauh yang lebih renggang. Saat kisi mengikuti kamera, hitung fase dari posisi dunia. Sembunyikan batas detail dengan transisi bertahap. Kabut menjaga horizon tanpa menutupi puncak yang perlu dihindari.

**Uji keselarasan.** Bekukan jam pada puncak, lereng dan lembah. Tampilkan penanda sampel CPU di atas mesh yang dirender dan bandingkan dengan posisi vertex dari keluaran shader debug. Periksa juga di antara vertex agar kesalahan interpolasi terlihat. Ulangi setelah perpindahan sektor, jeda dan pergantian kualitas. Target awal [ASSUMPTION] selisih vertikal maksimum 0,10 m di sekitar lambung pada laut tenang dan besar. Catat terpisah hasil puncak ekstrem.

## Kapal dan kamera

- Gunakan [RigidBody3D dan gaya pada posisi](https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html#class-rigidbody3d-method-apply-force). Sebarkan titik apung di kiri dan kanan bagian haluan, tengah dan buritan. Beri tiap titik bagian volume lambung sesuai bentuknya.
- Hitung gaya apung ke atas dari massa jenis air × gravitasi × volume terendam. Redam gerak relatif terhadap air. Titik kering tidak menghasilkan daya apung. Terapkan gaya dengan offset dari origin benda dalam sumbu dunia agar menghasilkan torsi.
- Kalibrasi terlebih dahulu di air diam. Berat dan jumlah gaya apung harus seimbang pada garis air desain. Pindahkan muatan ke satu sisi dan ukur kemiringan. Tambahkan dorongan propeler, kemudi, hambatan, angin dan arus satu per satu.
- Ikat kamera ke posisi kapal yang diperhalus. Redam roll kamera secara terpisah dari roll lambung. Gunakan lintasan zoom yang melewati titik aman di atas kabin dan berakhir pada dudukan kemudi. Atasi halangan kamera tanpa memindahkan kapal.
- Sediakan aksi bersama untuk gas, kemudi, zoom, interaksi, pancing dan menu. Sentuhan, mouse, keyboard dan controller memetakan aksi yang sama. Autopilot memberi perintah melalui jalur kemudi ini dan menyerahkan kendali saat ada input manual.

## Laut tanpa batas

Simpan posisi logis sebagai pasangan indeks sektor bilangan bulat dan offset lokal. Pertahankan simulasi fisik dekat pusat koordinat dengan [pergeseran titik acuan](https://docs.godotengine.org/en/stable/tutorials/physics/large_world_coordinates.html). Geser kapal, kamera, objek dan riwayat interpolasi bersama pada batas langkah fisika. Simpan kontribusi fase sektor dalam rentang satu putaran agar shader tidak menerima posisi yang sangat besar.

- Turunkan identitas pulau dari versi pembangkit, seed dan sektor. Simpan ID part yang diambil atau sisa persediaan. Kembali ke sektor atau memuat save tidak menggandakan loot.
- Gunakan aliran acak terpisah untuk cuaca, encounter, memancing dan kosmetik. Simpan keadaan yang diperlukan untuk melanjutkan perjalanan. Mengurangi partikel tidak mengubah hasil pancing.
- Aktifkan objek di sekitar kapal dan lepaskan representasi sektor jauh. Simpan perubahan permanen secara ringkas. Ukur ukuran save dan penggunaan memori setelah lintasan panjang serta perjalanan pulang.
- Pisahkan kejadian atmosferis dari objek fisik. Efek horor hanya menerima akses ke suara dan tampilan. Jangan mengirim tabrakan, kerusakan, perubahan kompas navigasi aktual atau input palsu.

## Layar dan perangkat

Pada mobile, simpan preferensi portrait, landscape atau otomatis. Terapkan portrait saat permainan dibuka pertama kali. Untuk pergantian saat runtime di iOS, konfigurasi proyek perlu mendukung [SCREEN_SENSOR](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#class-displayserver-method-screen-set-orientation). Periksa hasilnya saat aplikasi diluncurkan, dilanjutkan dan diputar di perangkat asli.

Gunakan Control dan container sesuai area aman. Saat ukuran berubah, atur ulang HUD dan framing tanpa memuat scene baru. Pertahankan mode kamera, jarak zoom, slot aktif dan hasil transaksi. Uji desktop dalam jendela yang bisa diubah ukurannya.

## Penyimpanan dan layanan

- Simpan preferensi perangkat terpisah dari slot di `user://`. Setiap slot memiliki ID, versi skema, mode, seed, posisi, waktu, ombak aktif, cuaca, kapal, sumber daya, inventaris, upgrade, saldo dalam sen USD virtual, XP, koleksi dan perubahan dunia. Tetapkan kebijakan koleksi lintas mode sebelum rilis.
- Simpan pada batas transaksi. Tulis snapshot sementara, baca dan validasi, pertahankan salinan valid sebelumnya, lalu ganti slot aktif. Jika penyimpanan gagal, beri tahu pemain dan pertahankan data lama. Uji migrasi dengan salinan data. Jangan menimpa versi yang lebih baru atau rusak.
- Simpan penalti dan pemulihan kapal dalam snapshot yang sama dengan ID kejadian. Saat melanjutkan, jangan menjalankan ulang transaksi yang sudah selesai. Uji keluar sebelum dan sesudah transaksi.
- Manual Save tersedia dari menu. [ASSUMPTION] Tambahkan autosave berkala dan saat aplikasi masuk latar. Saat kembali, lanjutkan dari jam simulasi tersimpan tanpa menghitung hari offline sebagai kelaparan.
- Mulai dari adapter toko dan iklan yang tidak aktif. Gameplay, radio lokal dan save tidak menunggu koneksi. Tawarkan iklan hanya saat siap dan dipilih pemain di mobile. Catat ID hadiah atau transaksi agar callback ganda tidak menambah saldo dua kali. Pisahkan hak kosmetik yang sudah diperoleh dari save perjalanan.

## Performa dan build

| Target awal [ASSUMPTION] | Anggaran waktu frame | Yang dikurangi lebih dulu |
|---|---|---|
| Mobile kelas awal, 30 FPS | 33,3 ms | Partikel, resolusi pantulan, bayangan jauh |
| Mobile kelas tinggi dan desktop, 60 FPS | 16,7 ms | Refraksi, jarak detail, kepadatan buih |

Ukur waktu CPU, GPU jika tersedia, persentil ke-95 waktu frame, memori dan suhu pada lintasan identik. Catat perangkat, OS, versi Godot, renderer, resolusi, orientasi, mode daya, durasi dan build. Pisahkan pengujian di editor dari hasil ekspor perangkat. Uji FFT sebagai eksperimen terpisah setelah pengukuran awal karena [dukungan compute shader pada mobile bervariasi](https://docs.godotengine.org/en/stable/tutorials/shaders/compute_shaders.html).

Siapkan ekspor untuk kelima target [GDD](GDD.md). Jadwalkan uji sentuh Android dan iOS sejak M1. [Ekspor iOS memerlukan macOS dan Xcode](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Catat target yang belum diuji bila perangkat atau lingkungan build belum tersedia.
