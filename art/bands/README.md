# Band istimewa dari Part (D75)

Orang, alat, dan pajangan band bergaya baru. Semuanya dari Part Roblox biasa, jadi tidak ada yang perlu diunggah. Hasilnya di dalam Roblox: `preview.jpg`.

| Berkas | Isi |
|---|---|
| `clinker_loom.py`, `indigo_parlor.py`, ... | Satu berkas per band: `MEMBERS` (orangnya), `ITEM` (alat yang dijual), `display()` (pajangan di depan plot) |
| `kit.py` | Bentuk dan warna. Koordinatnya u (kanan dilihat dari depan), y (atas), f (ke arah yang melihat), dalam stud |
| `people.py` | Ukuran badan (`Body`), kepala, mata, tangan, kaki, stik drum |
| `stands.py` | Alas pajangan yang sama untuk semua |
| `build.py` | Menulis `src/shared/ui/bands/<band>.luau`, dan memeriksa batas jumlah part |
| `look_bands.py` | Menggambar hasilnya dengan Blender, juga sebagai siluet hitam |

```
python art/bands/build.py                                        # semua band ke game
python art/bands/build.py --picture <folder> clinker_loom         # data gambar untuk Blender
<blender 4.2> -b -P art/bands/look_bands.py -- ...                # perintah lengkapnya di awal berkas itu
lune run tools/bands <folder> play|walk|sit|stand [band ..]       # bergerak dengan kode game, lalu Blender
```

## Aturan gaya
1. Setiap band memakai tempat asalnya: pekerja pengecoran memakai besi dan tungku, penjaga mercusuar adalah menaranya.
2. Semua orang punya wajah dan mata yang berkedip, dan ukuran badan sendiri: bahu, tinggi, dan lebar kepala berbeda.
3. Baju bersisi datar dan bersudut; kepala, tangan, dan ujung sepatu membulat.
4. Satu bentuk rambut atau topi yang besar per orang. Dilihat sebagai siluet hitam pun orangnya harus dikenali.
5. Satu cahaya hidup per band (bara, jendela kota, lampu mercusuar), kecil dan tidak menyilaukan.

## Yang perlu diketahui
- **Batas:** 160 part per orang, 110 per alat, 170 per pajangan. Setiap part orang dipindahkan di setiap frame.
- **`limb("Head")`** menentukan part itu ikut anggota badan yang mana. Part pertama kepala harus kotak besarnya, karena foto di daftar klien membidik ke sana.
- **`live("spin ...")`** membuat part bergerak sendiri: berputar, mengayun, melayang, berkedip, menyala bergantian, berasap. Daftarnya di awal `src/client/world/Live.luau`.
- **Warna yang menyala** ditulis seperti yang ingin dilihat. Roblox menampilkan Neon jauh lebih terang, jadi game mengoreksinya sendiri (`src/shared/ui/Neon.luau`).

## Band baru
1. Salin berkas band yang mirip, ubah, lalu tambahkan namanya di `BANDS` pada `build.py`.
2. Tambahkan band ke `src/shared/config/bands.luau` dengan `made = true`.
3. Jalankan `build.py`, lalu `lune run tests/run BandArt` dan `lune run tests/run SpecialBands`.
4. Lihat gambarnya dari depan, samping, belakang, dan sebagai siluet.
