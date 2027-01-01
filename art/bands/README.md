# Band istimewa dari Part (D75, D76)

Orang, alat, dan pajangan semua band istimewa. Semuanya dari Part Roblox biasa, jadi tidak ada yang perlu diunggah. Hasilnya di dalam game: `preview.jpg`.

| Berkas | Isi |
|---|---|
| `clinker_loom.py`, `indigo_parlor.py`, ... | Satu berkas per band: `MEMBERS` (orangnya), `ITEM` (alat yang dijual), `display()` (pajangan di depan plot) |
| `kit.py` | Bentuk dan warna. Koordinatnya u (kanan dilihat dari depan), y (atas), f (ke arah yang melihat), dalam stud |
| `people.py` | Ukuran badan (`Body`), kepala, mata, tangan, kaki, rok, stik drum |
| `pieces.py` | Yang dipakai beberapa band: bulan sabit, jubah, sayap, kepang, lonceng, kerang, cahaya yang mengitari |
| `instruments.py` | Gitar listrik dan gitar akustik dasar untuk band Rare |
| `stands.py` | Alas pajangan: `plinth` untuk Rare dan Epic, `throne` untuk Legendary |
| `build.py` | Daftar band dan grade-nya. Menulis `src/shared/ui/bands/<band>.luau`, dan memeriksa batas jumlah part |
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
5. Cahaya kecil dan tidak menyilaukan, dan jumlahnya menurut grade.

| Grade | Yang membedakannya | Batas part: orang, alat, pajangan | Tinggi pajangan |
|---|---|---|---|
| Rare | tanpa cahaya; asap boleh | 136, 90, 136 | 4,95 |
| Epic | satu cahaya hidup | 180, 110, 170 | 4,95 |
| Legendary | siluet lebih besar, satu benda besar yang bergerak, dua warna cahaya | 200, 150, 230 | 4,95 |
| Mythical | hampir semuanya bergerak, tiga warna cahaya; berdiri di kolam | 252, 170, 300 | 5,9 |

## Yang perlu diketahui
- **Batasnya ketat** karena setiap part orang dipindahkan di setiap frame. `build.py` menolak menulis kalau ada yang lewat.
- **Lihat dari jarak main.** Bentuk yang bagus dari dekat bisa jadi pecahan dari jauh; pola yang teratur tetap terbaca.
- **`limb("Head")`** menentukan part itu ikut anggota badan yang mana. Part pertama kepala harus kotak besarnya, karena foto di daftar klien membidik ke sana.
- **`live("spin ...")`** membuat part bergerak sendiri: berputar, mengayun, melayang, berkedip, menyala bergantian, berasap, memercik. Daftarnya di awal `src/client/world/Live.luau`.
- **Warna yang menyala** ditulis seperti yang ingin dilihat. Roblox menampilkan Neon jauh lebih terang, jadi game mengoreksinya sendiri (`src/shared/ui/Neon.luau`).

## Band baru
1. Salin berkas band dengan grade yang sama, ubah, lalu tambahkan nama dan grade-nya di `BANDS` pada `build.py`.
2. Tambahkan band ke `src/shared/config/bands.luau`, dan sesuaikan jumlahnya di `tests/BandArt.spec.luau`.
3. Jalankan `build.py`, lalu `lune run tests/run BandArt` dan `lune run tests/run SpecialBands`.
4. Lihat gambarnya dari depan, samping, belakang, dan sebagai siluet.
