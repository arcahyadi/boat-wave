# Boat Wave — Panduan seni dan suara

**Arah visual D-007 dan D-008** · 2026-12-13 · [GDD](GDD.md#decisions) · [Teknik laut](TDD.md#permukaan-air) · [Rencana uji](ROADMAP.md#prototipe-visual)

**Prototipe visual offline, 14 Desember 2026.** Pemain mematikan mesin. Sinar sore menyentuh lis lambung, tali tambat dan ujung joran. Riak memecah bayangan perahu di sekitar pelampung. Saat angin naik, pantulan langit pecah, sisi bawah ombak menggelap dan buih tertiup melintasi puncak. Saat malam, cahaya hangat dari panel menyentuh tepian kaca yang basah.

Gaya semi-realistis sinematik harus terbaca sambil mengemudi. Tanpa HUD atau radio, pemain masih bisa memperkirakan arah angin, membedakan lereng dan lembah, lalu memilih sudut mendaki ombak.

## Referensi dan batas penggunaan

| Referensi | Hal yang dipelajari | Penerapan Boat Wave |
|---|---|---|
| Storm Run · [video](https://x.com/prasenx/status/2131815679796052441) · [demo](https://x.com/prasenx/status/2131816877664145573) · [catatan pengembang](https://github.com/StarKnightt/storm-run) | Kedalaman air, bentuk buih, kilau bahan basah, kontras cahaya hangat dan badai dingin | Acuan visual saja. Boat Wave menentukan sendiri bentuk kapal, tata letak dek, kamera, lokasi dan cara bermain. |
| DREDGE, acuan awal | Siluet kapal mudah dikenali dari jauh | Pertahankan keterbacaan siluet. D-007 menggantikan gaya bahan yang dilukis. |
| [Godot Ocean Waves, AntzGames](https://youtu.be/tnCUzDhBGB0) | Pada gambar pratinjau, puncak tidak beraturan, buih mengikuti lereng dan laut jauh melebur ke kabut | Pertahankan skala gelombang dan kontras puncak saat dilihat dari buritan maupun kemudi. |
| [GodotOceanWaves, 2Retr0](https://github.com/2Retr0/GodotOceanWaves) | Gelombang spektral, cahaya, buih yang meluruh dan percikan | Pembanding tampilan laut terbuka saat berangin. |
| [Godot Water Shader, Emilje](https://github.com/emilje/godot-water-shader) | Gelombang Gerstner, buih persisten dan batas pertemuan air dengan benda | Pembanding prototipe air di sekitar lambung. |

Beberapa cuplikan Storm Run ditinjau dari buritan, samping dan kemudi. Video Godot Ocean Waves ditinjau melalui deskripsi dan gambar pratinjau. Tidak ada aset atau kode referensi yang diimpor.

## Titik awal Boat Wave

Gambar berikut berasal dari prototipe lama. Gunakan untuk menentukan bagian yang paling perlu diperbaiki. Rekam ulang kondisi yang sama pada kedua versi untuk perbandingan akhir.

| Gambar | Yang sudah terbaca | Perbaikan pertama |
|---|---|---|
| [Memancing, portrait](media/fishing.png) | Kehangatan sore, joran dan posisi pelampung | Pecah pantulan luas dengan riak kecil di sekitar senar. Jaga kontras pelampung saat tersorot matahari. |
| [Badai siang, buritan](media/storm.png) | Arah kapal dan peringatan ombak | Bedakan warna kabut, lereng dan bibir ombak. Pecah bidang buih putih menjadi jejak yang menipis di belakang puncak. |
| [Kemudi, landscape](media/android-helm.png) | Kompas, peta, deret meter dan kilau air | Bedakan pantulan cat, kaca meter dan logam. Uji apakah jarum tetap terlihat ketika cahaya datang dari samping. |
| [Laut dan satwa](media/wildlife.png) | Jarak relatif perahu, paus dan pulau | Perjelas pertemuan air dengan tubuh paus dan lambung. Jaga variasi kontras dari objek dekat sampai pesisir jauh. |

## Kapal dan dunia

- **Siluet.** Mulai dari perahu motor yang sudah ada. Sesuaikan haluan, atap dan ruang kerja tiap kelas dengan fungsi kapal. Periksa dari jauh apakah perahu awal, kapal nelayan, cabin cruiser, kapal ekspedisi, kapal lepas pantai dan yacht mudah dibedakan. Sisakan ruang untuk lintasan joran dan pandangan ke ombak.
- **Dari kemudi.** Sesuaikan [kaca lipat](features/atmosphere/design.md#kaca-depan-perahu-awal) dengan panel perahu awal. Pertahankan kompas, roda dan meter analog dalam pandangan. Saat terlipat, bingkai tidak menutupi jarum atau jalur ke haluan di layar portrait.
- **Bahan.** Pilih cat, kayu, logam dan kain sesuai kelas kapal. Serat kayu mengikuti panjang papan, cat memperlihatkan warna pilihan pemain, tepi logam memantulkan garis cahaya sempit dan tali tetap kusam. Bandingkan bagian yang kering dan terguyur hujan di bawah cahaya yang sama.
- **Dunia.** Kabut dan pantulan membantu pemain menaksir jarak ke kayu terapung, peti atau pulau yang baru terlihat. Sesuaikan warna langit dan air dengan bioma. Jaga kelangkaan daratan dan kebebasan memilih arah.

### Palet uji

Usulan awal [ASSUMPTION]. Warna ini adalah titik awal untuk bahan dan pencahayaan. Bandingkan hasil akhir dalam adegan yang sama.

| Laut dalam | Air tropis | Buih | Kayu | Senja | Kabut |
|---|---|---|---|---|---|
| `#162D3D` | `#328B89` | `#DCE9DC` | `#80553D` | `#E98B53` | `#879DA8` |

## Cahaya sepanjang pelayaran

| Kondisi | Yang dilihat pemain | Tanda berhasil |
|---|---|---|
| Tenang | Langit cerah, cahaya hangat di dek, riak halus dan bayang-bayang lembut | Pelampung pancing dan kayu terapung terpisah dari kilau air. |
| Senja | Pantulan emas terputus di lereng yang menghadap matahari. Sisi lain kapal mulai dingin. | Saat kapal berbelok, pita cahaya bergeser mengikuti sudut pandang. Arah ombak tetap terbaca saat melawan cahaya. |
| Badai malam | Laut biru gelap, cahaya menembus bibir ombak, buih terbawa angin, lentera hangat dekat kemudi | Di sela kilat, pemain bisa membaca kompas dan melihat puncak berikutnya. Kilat tidak menghapus peringatan atau membutakan pemain setelahnya. |

## Permukaan laut

| Lapisan | Arah visual | Cara menilai |
|---|---|---|
| Gelombang | Punggung panjang dan puncak asimetris. Lereng yang menghadap langit lebih terang. | Matikan buih dan lihat apakah arah gelombang besar masih terbaca. |
| Buih | Sapuan terang pecah di puncak, tertinggal sebentar lalu larut. | Bekukan gambar. Hindari pola putih berulang seperti kisi. |
| Lambung | Air tersibak di haluan, percikan ketika menghantam air dan jejak V di buritan. | Matikan mesin. Jejak lama memudar ketika laju turun. |
| Cahaya | Pantulan matahari terputus mengikuti riak. Saat malam, cahaya bulan dan lampu navigasi membantu membaca jarak. | Putar kamera ke arah sumber cahaya. Pastikan kayu terapung masih terlihat. |
| Jarak | Kabut mengurangi kontras laut jauh. Bioluminesensi mengikuti gangguan pada air di bioma terkait. | Amati horizon saat berpindah sektor dan kualitas grafis. |

## Komposisi

**C3 — HUD transparan dengan aksen nautika.** Sisakan jalur dari haluan ke cakrawala untuk membaca ombak. Gunakan garis tipis ala skala kompas dan bidang gelap lokal di belakang angka. Sertakan bentuk ikon atau teks selain warna untuk peringatan.

| Tampilan | Kamera | HUD dan kontrol |
|---|---|---|
| Portrait bawaan | Kapal di tengah bawah. Naikkan kamera secukupnya agar lereng berikutnya terlihat. | Kemudi dan gas dekat ibu jari. Aksi pancing dan interaksi muncul sesuai konteks. |
| Landscape | Perluas pandangan samping untuk membaca gelombang silang. | Kemudi di kiri, gas dan aksi di kanan. Tempatkan radar di sudut setelah terbuka. |
| Kemudi | Tempatkan panel di bawah. Jaga pandangan ke arah ombak baik saat kaca terlipat maupun tegak. | Hindari duplikasi instrumen yang sudah terbaca. Pertahankan akses Instrumen, Settings dan zoom keluar. |

Uji saat siang menyilaukan, badai malam, layar berponi dan jendela desktop sempit. Putar perangkat saat memancing. Umpan, hasil tarikan dan kontrol harus tetap bisa diikuti.

## Suara

**E5 — Radio lokal.** Sediakan pilihan lo-fi, piano ambient, gitar akustik dan musik dinamis sesuai kondisi laut. Prakiraan cuaca dan transmisi misterius bisa hadir di saluran tersendiri. Nama stasiun belum ditetapkan. Semua materi pemutaran tersedia offline.

Saat radio dimatikan, pertahankan lapisan suara berikut.

- **Dekat.** RPM mesin, getaran lambung, klakson, tali dan hujan di papan. Kaca tegak menambahkan bunyi tetesan di depan pemain dan sapuan saat wiper bekerja. Suara benturan mengikuti laju relatif saat lambung menyentuh air.
- **Jauh.** Angin, gemuruh laut, paus dan guntur. Dari kemudi terbuka, angin tetap terdengar dari samping meski kaca naik. Redaman kabin penuh hanya berlaku untuk kapal tertutup.
- **Misteri.** Laut mendadak sunyi, bayangan di bawah kapal, cahaya mercusuar hilang dalam kabut atau kapal kosong dengan lampu menyala. Saat radio mati, jangan paksa transmisi terdengar. Jaga peringatan Survival tetap terbaca.

## Asal aset prototipe

- [Pembuatan subset font](../tools/subset_languages.py) memakai [Noto Sans JP](https://github.com/google/fonts/tree/97b86ff6f36da243cc5de16185f9e82eebec2970/ofl/notosansjp), [Noto Sans SC](https://github.com/google/fonts/tree/97b86ff6f36da243cc5de16185f9e82eebec2970/ofl/notosanssc) dan [Noto Sans KR](https://github.com/google/fonts/tree/97b86ff6f36da243cc5de16185f9e82eebec2970/ofl/notosanskr) dari Google Fonts. Lisensi SIL Open Font License ikut dikemas untuk [Jepang](../game/art/fonts/boat-ja-OFL.txt), [Mandarin Sederhana](../game/art/fonts/boat-zh_CN-OFL.txt) dan [Korea](../game/art/fonts/boat-ko-OFL.txt). Ketiga subset tersedia tanpa jaringan.

- [Data cuaca](../tools/bake_weather.py) menghasilkan kemiringan riak, kepadatan awan dan pola buih. [Panel instrumen](../tools/bake_dials.py) mencetak skala dan label dengan font Outfit. Keduanya memakai data orisinal dan dapat dibuat ulang menggunakan Python, NumPy dan Pillow.

- [Forge](../game/art/forge.gd), [Shipyard](../game/boat/shipyard.gd) dan [MarineProps](../game/world/props.gd) menyusun mesh orisinal secara prosedural. Panel kemudi, joran dan ikon dibuat untuk proyek ini. [Ilustrasi ikan](../game/ui/fish_print.gd) digambar oleh Control. Splash berasal dari [logo judul](../game/ui/title_art.gd) melalui [render_splash.gd](../tools/render_splash.gd).
- [bake_fields.py](../tools/bake_fields.py) menghasilkan data tekstur untuk riak, cat, buih, kaca dan awan. [bake_audio.py](../tools/bake_audio.py) menyintesis 17 berkas OGG termasuk empat kanal musik, suara pengunci kaca dan sapuan wiper. Keduanya bisa dibuat ulang tanpa aset referensi eksternal.
- Font [Fraunces](https://github.com/google/fonts/tree/main/ofl/fraunces) dan [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) memakai SIL Open Font License. Salinan [lisensi Fraunces](../game/art/fonts/fraunces-OFL.txt) dan [lisensi Outfit](../game/art/fonts/outfit-OFL.txt) disertakan.
- [Lisensi Godot](../game/art/godot-license.txt) dan [atribusi komponen](../game/art/godot-copyright.txt) tersimpan bersama game. Tidak ada model, audio atau tekstur yang diambil dari permainan atau video referensi.

## Alur pembuatan aset

Uji siluet dan letak engsel lebih dahulu dengan bentuk sederhana di Godot. Untuk model dari Blender, periksa skala, pivot, garis air dan material sesudah ekspor glTF/GLB. Simpan asal dan izin penggunaan aset audio, font dan model. Bandingkan build lama dan baru dengan sudut, cuaca dan waktu simulasi yang sama untuk tiap kondisi berikut.

1. **Tenang, pagi, portrait.** Mesin mati dan kaca terlipat. Serat kayu, riak kecil dan titik pancing terbaca.
2. **Ombak samping, senja, landscape.** Buih memperlihatkan arah puncak, lambung miring dan horizon tetap nyaman dilihat.
3. **Badai, malam, kemudi.** Naikkan kaca, hidupkan wiper, lalu lipat kembali. Pastikan sapuan membuka pandangan ke kayu terapung dan tetesan mengikuti kaca. Kilat, hujan dan HUD tidak menutupi jalur secara bersamaan.
