# Boat Wave — Panduan seni dan suara

**A4 · B3 · C3 · D3 · E5** · 2026-12-13 · [GDD](GDD.md) · [Teknik laut](TDD.md#permukaan-air)

**Gambar acuan untuk tim.** Perahu motor bercat krem mendaki lereng air biru kehijauan. Pinggiran cat terkelupas di dekat tambatan. Cahaya senja memantul putus-putus di antara dua puncak. Buih putih bergerak melintang di depan haluan. Bahkan dengan radio mati dan HUD tersembunyi, pemain bisa membaca arah angin dan memilih jalur.

## Referensi dan batas penggunaan

| Referensi | Hal yang dipelajari | Penerapan Boat Wave |
|---|---|---|
| DREDGE | Bentuk sederhana, bahan terasa dilukis, siluet mudah dikenali dari jauh | Rancang sendiri bentuk kabin, lambung, palet, proporsi, ikon dan tekstur. |
| [Godot Ocean Waves, AntzGames](https://youtu.be/tnCUzDhBGB0) | Pada gambar pratinjau, puncak tidak beraturan, buih mengikuti lereng dan laut jauh melebur ke kabut | Pertahankan skala gelombang dan kontras puncak saat dilihat dari buritan maupun kemudi. |
| [GodotOceanWaves, 2Retr0](https://github.com/2Retr0/GodotOceanWaves) | Gelombang spektral, cahaya, buih yang meluruh dan percikan | Pembanding tampilan laut terbuka saat berangin. |
| [Godot Water Shader, Emilje](https://github.com/emilje/godot-water-shader) | Gelombang Gerstner, buih persisten dan batas pertemuan air dengan benda | Pembanding prototipe air di sekitar lambung. |

Referensi video ditinjau lewat deskripsi dan gambar pratinjau. Gerak sepanjang video belum diverifikasi. Tidak ada aset atau kode referensi yang diimpor.

## A4 dan D3 — Kapal dan dunia

- Bangun massa besar terlebih dahulu. Bedakan kapal dari bentuk haluan, tinggi kabin dan garis buritan. Uji motorboat, kapal nelayan, cabin cruiser, kapal ekspedisi, offshore vessel dan yacht sebagai siluet gelap.
- Lukis arah serat kayu, variasi warna cat, karat di bawah baut dan bekas air dekat garis apung. Sisakan bidang lebar yang tenang. Saat zoom ke kemudi, detail utama berpindah ke kaca, panel, wiper dan tepi cat.
- Dunia memadukan kayu, logam, meter analog dan peralatan navigasi modern. Gunakan warna lampu kabin yang hangat sebagai titik fokus saat laut dan langit mendingin.

### Palet uji

Usulan awal [ASSUMPTION]. Warna ini adalah titik awal untuk bahan dan pencahayaan. Bandingkan hasil akhir dalam adegan yang sama.

| Laut dalam | Air tropis | Buih | Kayu | Senja | Kabut |
|---|---|---|---|---|---|
| `#162D3D` | `#328B89` | `#DCE9DC` | `#80553D` | `#E98B53` | `#879DA8` |

## B3 — Permukaan laut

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
| Kemudi | Sisakan bagian panel di bawah dan garis horizon di balik kaca. | Hindari duplikasi instrumen yang sudah terbaca. Pertahankan akses Settings dan zoom keluar. |

Uji saat siang menyilaukan, badai malam, layar berponi dan jendela desktop sempit. Putar perangkat saat memancing. Umpan, hasil tarikan dan kontrol harus tetap bisa diikuti.

## Suara

**E5 — Radio lokal.** Sediakan pilihan lo-fi, piano ambient, gitar akustik dan musik dinamis sesuai kondisi laut. Prakiraan cuaca dan transmisi misterius bisa hadir di saluran tersendiri. Nama stasiun belum ditetapkan. Semua materi pemutaran tersedia offline.

Saat radio dimatikan, pertahankan lapisan suara berikut.

- **Dekat.** RPM mesin, getaran lambung, wiper, klakson, tali dan hujan pada kaca. Suara benturan mengikuti laju relatif saat lambung menyentuh air.
- **Jauh.** Angin, gemuruh laut, paus dan guntur. Dari kemudi, redam frekuensi tinggi suara luar agar kabin terasa tertutup.
- **Misteri.** Laut mendadak sunyi, bayangan di bawah kapal, cahaya mercusuar hilang dalam kabut atau kapal kosong dengan lampu menyala. Saat radio mati, jangan paksa transmisi terdengar. Jaga peringatan Survival tetap terbaca.

## Asal aset prototipe

- [Forge](../game/art/forge.gd), [Shipyard](../game/boat/shipyard.gd) dan [MarineProps](../game/world/props.gd) menyusun mesh orisinal secara prosedural. Panel kemudi, joran dan ikon dibuat untuk proyek ini. [Ilustrasi ikan](../game/ui/fish_print.gd) digambar oleh Control. Splash berasal dari [logo judul](../game/ui/title_art.gd) melalui [render_splash.gd](../tools/render_splash.gd).
- [bake_fields.py](../tools/bake_fields.py) menghasilkan data tekstur untuk riak, cat, buih, kaca dan awan. [bake_audio.py](../tools/bake_audio.py) menyintesis 15 berkas OGG termasuk empat kanal musik. Keduanya bisa dibuat ulang tanpa aset referensi eksternal.
- Font [Fraunces](https://github.com/google/fonts/tree/main/ofl/fraunces) dan [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) memakai SIL Open Font License. Salinan [lisensi Fraunces](../game/art/fonts/fraunces-OFL.txt) dan [lisensi Outfit](../game/art/fonts/outfit-OFL.txt) disertakan.
- [Lisensi Godot](../game/art/godot-license.txt) dan [atribusi komponen](../game/art/godot-copyright.txt) tersimpan bersama game. Tidak ada model, audio atau tekstur yang diambil dari permainan atau video referensi.

## Alur pembuatan aset

Usulan kerja dari bentuk kasar di Blender → uji siluet bersama kapal → tekstur orisinal → ekspor glTF/GLB → periksa skala, pivot, garis air, material dan tampilan pada perangkat. Simpan asal dan izin penggunaan aset audio, font dan model. Periksa tiga gambar dari adegan yang sama sebelum menerima perubahan tampilan.

1. **Tenang, pagi, portrait.** Mesin mati. Serat kayu, riak kecil dan titik pancing terbaca.
2. **Ombak samping, senja, landscape.** Buih memperlihatkan arah puncak, lambung miring dan horizon tetap nyaman dilihat.
3. **Badai, malam, kemudi.** Wiper membuka pandangan ke kayu terapung. Kilat, hujan dan HUD tidak menutupi jalur secara bersamaan.
