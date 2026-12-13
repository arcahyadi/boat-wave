# Boat Wave

Proyek game 3D single-player di Godot 4. Gunakan Bahasa Indonesia untuk diskusi dengan pemilik proyek. Bekerjalah di dalam direktori Boat Wave dan hormati ruang lingkup tugas saat ini.

## Mulai dari keputusan proyek

- [GDD](docs/GDD.md) memuat tujuan, mode, keputusan dan indeks fitur. Ikuti tautan desain fitur untuk aturan dan angka.
- [TDD](docs/TDD.md) berisi rancangan teknis. Bedakan usulan dari perilaku kode yang sudah dibuktikan.
- [Panduan seni](docs/ART_DIRECTION.md) mengatur tampilan, audio dan referensi. Gunakan aset orisinal atau berizin dan catat sumbernya.
- [Roadmap](docs/ROADMAP.md) memberikan urutan pengujian. Sesuaikan dengan instruksi terbaru pemilik proyek.

## Batas desain

- Pemain mengendalikan kapal. Semua interaksi berlangsung dari kapal. Horor hanya atmosferis.
- Pertahankan gameplay dan save lokal ketika jaringan, iklan atau toko tidak tersedia. Jangan menaruh pembelian wajib di jalur progres.
- Jaga fase ombak fisik dan visual selaras. Uji kamera buritan serta kemudi. Periksa portrait bawaan mobile, landscape dan desktop saat mengubah UI.
- Pertahankan kompatibilitas slot yang sudah ada. Uji migrasi pada salinan dan pisahkan preferensi perangkat dari progres perjalanan.

## Skill lokal

Kerjakan dalam satu sesi tanpa subagent. Gunakan hanya skill lokal proyek dalam `.agents/skills/<nama>/SKILL.md`. Baca petunjuknya sebelum memakai skill. Catat hasil verifikasi dan pekerjaan tersisa di [catatan progres](PROGRESS.md) pada setiap checkpoint.

| Tugas | Skill |
|---|---|
| Dokumentasi desain | `game-docs` |
| Scene, GDScript dan pengujian | `godot-nodes-scenes`, `godot-gdscript`, `godot-gdscript-headless-testing` |
| Ombak dan kapal | `godot-shaders`, `godot-physics`, `physics-tuning` |
| Kamera, input dan HUD | `camera-systems`, `input-systems`, `godot-ui-control` |
| Dunia dan penyimpanan | `procedural-gen`, `save-systems` |
| Audio, performa dan build | `godot-audio`, `performance-optimization`, `godot-export` |

## Verifikasi perubahan

Perbarui keputusan, status fitur dan tautan terkait ketika desain berubah. Pertahankan tanda `[ASSUMPTION]` untuk angka uji yang belum disepakati. Periksa dokumentasi dari akar proyek dengan perintah berikut.

```powershell
python ./.agents/skills/game-docs/scripts/check_docs.py docs --strict
```

Untuk perubahan kode, jalankan uji yang relevan dengan versi Godot proyek. Catat build, perangkat, langkah dan hasil. Bedakan pemeriksaan dokumen, pengujian headless, uji visual dan pengujian perangkat nyata. Laporkan keterbatasan yang belum teruji.
