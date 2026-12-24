# Star Care

Aplikasi Windows ringan untuk melihat kondisi laptop, membersihkan sampah, dan menemukan file besar serta duplikat. Dibuat oleh **StarTer**.

![Halaman Kondisi Star Care](docs/kondisi.png)

## Fitur

- **Kondisi:** skor kesehatan 0-100, baterai, disk, memori, prosesor, dan antivirus, dengan model laptop 3D yang bisa diputar.
- **Sampah:** ukuran Recycle Bin, file sementara, dan cache.
- **File besar:** 100 file yang paling banyak memakai ruang di disk.
- **Duplikat:** file minimal 1 MB yang isinya sama persis, bisa diurutkan dan dipilih.

## Cara pasang

1. [Unduh StarCare-Setup.exe](https://github.com/fakeakun1910/Starcare-bystarter/releases/latest/download/StarCare-Setup.exe).
2. Klik dua kali, lalu ikuti langkahnya. Tidak perlu izin administrator.
3. Buka **Star Care** dari desktop atau Start Menu.

Untuk Windows 10 atau 11. Aplikasi ini belum ditandatangani secara digital, jadi Windows bisa menampilkan peringatan saat pertama dibuka. Untuk menghapusnya, buka **Settings > Apps > Installed apps**.

Tanpa pemasangan: unduh `StarCare.zip` dari halaman **Releases**, ekstrak, lalu buka `Star Care.bat`.

## Yang perlu diketahui

- File besar dan duplikat dipindahkan ke Recycle Bin. Tombol **Bersihkan** di halaman Sampah menghapus permanen setelah konfirmasi.
- File sistem dan aplikasi tidak bisa dihapus dari Star Care, dan satu salinan duplikat selalu disisakan.
- Duplikat bisa saja masih dipakai sebuah proyek. Periksa lokasinya sebelum menghapus.
- Skor kesehatan adalah perkiraan buatan StarTer, bukan standar resmi: baterai 30%, kondisi disk 25%, ruang disk 25%, memori 10%, antivirus 10%.

## Privasi

Pemeriksaan berjalan di laptop sendiri dan hasilnya tidak dikirim ke mana pun. Internet hanya dipakai untuk mengecek versi baru di GitHub.

## Untuk pengembang

- `app/`: aplikasi yang dibagikan (PowerShell dan C#, tampilan satu file HTML)
- `ui/`: sumber tampilan (React, Tailwind CSS, Three.js)
- `installer/`: pemasang dan peluncur (NSIS)
- `model/`: skrip Blender untuk model laptop

```
cd ui
npm install
npm run build
```

Salin `ui/dist/index.html` ke `app/tampilan.html`.

Merilis versi baru:

1. Naikkan nomor versi di `app/StarCare.ps1`, `installer/peluncur.nsi`, dan `installer/pemasang.nsi`.
2. Di folder `installer`, jalankan `makensis peluncur.nsi`, lalu `makensis pemasang.nsi`.
3. Buat `StarCare.zip` berisi folder `StarCare` dengan isi `app/`.
4. Buat rilis dengan tag seperti `v1.2.0` dan unggah **kedua** berkas: `StarCare-Setup.exe` untuk pengguna baru, `StarCare.zip` untuk tombol **Perbarui**.

## Lisensi

Hak cipta (c) 2026 StarTer. Lisensi library yang dipakai ada di `app/LISENSI-PIHAK-KETIGA.txt`.
