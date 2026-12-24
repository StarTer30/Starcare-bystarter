# Star Care

Aplikasi Windows ringan untuk melihat kondisi laptop, membersihkan sampah, dan menemukan file besar serta duplikat. Dibuat oleh **starcorp**.

![Halaman Kondisi Star Care](docs/kondisi.png)

## Fitur

- **Kondisi:** skor kesehatan 0-100, baterai, disk, memori, prosesor, dan antivirus, dengan model laptop 3D yang bisa diputar.
- **Sampah:** ukuran Recycle Bin, file sementara, dan cache.
- **File besar:** 100 file yang paling banyak memakai ruang di disk.
- **Duplikat:** file minimal 1 MB yang isinya sama persis, bisa diurutkan dan dipilih.

## Cara pakai

1. Unduh `StarCare.zip` dari halaman **Releases**.
2. Klik kanan ZIP, pilih **Extract All**.
3. Buka `Star Care.bat`.

Untuk Windows 10 atau 11. Tidak perlu instal. Aplikasi ini belum ditandatangani secara digital, jadi Windows bisa menampilkan peringatan saat pertama dibuka.

## Yang perlu diketahui

- File besar dan duplikat dipindahkan ke Recycle Bin. Tombol **Bersihkan** di halaman Sampah menghapus permanen setelah konfirmasi.
- File sistem dan aplikasi tidak bisa dihapus dari Star Care, dan satu salinan duplikat selalu disisakan.
- Duplikat bisa saja masih dipakai sebuah proyek. Periksa lokasinya sebelum menghapus.
- Skor kesehatan adalah perkiraan buatan starcorp, bukan standar resmi: baterai 30%, kondisi disk 25%, ruang disk 25%, memori 10%, antivirus 10%.

## Privasi

Pemeriksaan berjalan di laptop sendiri dan hasilnya tidak dikirim ke mana pun. Internet hanya dipakai untuk mengecek versi baru di GitHub.

## Untuk pengembang

- `app/`: aplikasi yang dibagikan (PowerShell dan C#, tampilan satu file HTML)
- `ui/`: sumber tampilan (React, Tailwind CSS, Three.js)
- `model/`: skrip Blender untuk model laptop

```
cd ui
npm install
npm run build
```

Salin `ui/dist/index.html` ke `app/tampilan.html`.

Merilis versi baru: naikkan `$Version` di `app/StarCare.ps1`, buat ZIP berisi folder `StarCare` dengan isi `app/`, lalu unggah sebagai `StarCare.zip` pada rilis dengan tag seperti `v1.1.0`. Aplikasi pengguna akan menampilkan tombol **Perbarui**.

## Lisensi

Hak cipta (c) 2026 starcorp. Lisensi library yang dipakai ada di `app/LISENSI-PIHAK-KETIGA.txt`.
