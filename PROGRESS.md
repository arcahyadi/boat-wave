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
