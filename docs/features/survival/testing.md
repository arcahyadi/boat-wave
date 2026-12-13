# Verifikasi survival

[GDD](../../GDD.md) · [Desain](design.md) · [Implementasi](implementation.md) · [Pengujian](testing.md)

Prototipe 0.1.0, Windows x64, Godot 4.8 stable, 13 Desember 2026. Jalankan [suite pengujian](../../../tools/test.ps1) dengan `-Graphics -Long` dari akar proyek untuk menyertakan lintasan panjang dan GPU.

- [x] Tenggelam di Survival, simpan hasil pemulihan dan pastikan penalti tidak berulang. Coba kerusakan di Creative. *(test_voyage.gd memeriksa jumlah, koordinat, perlindungan dan kekebalan Creative)*
- [x] Ukur frekuensi berhenti dan waktu kembali berlayar dalam simulasi tanpa bantuan layanan. *(test_survival_run.gd, seed 5819, dua pelayaran 40 menit pada 60 Hz)*
- [ ] Amati pilihan bekal, istirahat dan perbaikan dalam sesi panjang dengan pemain baru. *(not proven: perlu uji pemain)*

## Pengukuran pelayaran

Jalankan [skrip Survival](../../../game/tests/test_survival_run.gd) dari akar proyek. Durasi bawaan lima menit. Tambahkan `--long` untuk 40 menit aktif. Simulasi mengendalikan perahu awal, mengambil persediaan, membuka menu dan memilih tindakan saat diperlukan. Setiap proses memakai slot QA tersendiri. Waktu di menu tidak dihitung.

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/test_survival_run.gd -- --long --seed=5819
godot --headless --path game --fixed-fps 60 --script res://tests/test_survival_run.gd -- --long --seed=5819 --auto-pickup
```

| Pengukuran | Manual | Ambil otomatis aktif |
|---|---:|---:|
| Jarak | 16,77 km | 17,45 km |
| Barang diambil | 48 manual | 41 otomatis dan 13 manual |
| Waktu mengumpulkan dua part tambahan | 20,9 dtk | 21,5 dtk |
| Waktu saldo mencapai harga kapal nelayan | 6 mnt 35 dtk | 7 mnt 9 dtk |
| Berhenti untuk istirahat | 3 kali | 2 kali |
| Total waktu berhenti | 186,3 dtk | 92,2 dtk |
| Jeda terpanjang | 75,3 dtk | 57,8 dtk |
| Pemulihan setelah tenggelam | 3 kali | 3 kali |

Kedua pelayaran melewati tujuh wilayah dengan enam kondisi cuaca. Saldo dan part awal sudah cukup untuk upgrade pertama. Simulasi mempertahankan perahu standar sepanjang perjalanan. Rute berubah mengikuti kemudi dan posisi barang sehingga selisih hasil juga mencakup perbedaan lintasan.
