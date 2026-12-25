# Animasi buka kotak Encore

Dua belas film pendek, satu untuk setiap isi kotak (6 kotak × Legend atau Mythic). Semuanya dibuat di Blender dari model yang sudah ada di folder `encore`: kotak (`boxes.py`), alat (`items.py`), pemain (`figures.py`), aura (`auras.py`), dan panggung (`r_stage.py`). Legend 13 detik, Mythic 13,5 detik, 1920 × 1080, 30 fps.

Hasilnya ada di `art/openings/`: 12 video, 12 berkas `.blend`, dan satu video gabungan untuk Roblox.

## Jalan ceritanya

Setiap film punya empat babak: kotaknya membuka kunci sendiri, gemboknya memilih (oranye = Legend, anggur = Mythic), alatnya muncul, lalu pemainnya berdiri di Encore Stage. Sampai gembok memilih (detik ke-5), kedua film dari satu kotak persis sama. Mythic selalu terlihat seperti Legend dulu, baru berbalik.

| Kotak | Cara membuka kunci | Legend | Mythic |
|---|---|---|---|
| Gitar | Jatuh dari langit, empat pengait dan sabuk lepas | **Forgefire**: ditempa tiga pukulan di dalam api | **Stormsplit**: petir merobek tutup, gitar terbelah lalu disatukan |
| Keyboard | Turun berputar, tuts di tutupnya main sendiri | **Frostkeys**: embun beku, lalu pemain keluar dari balok es | **Prismatica**: satu sinar putih pecah jadi tujuh warna |
| Drum | Dipukul dari dalam kain sampai talinya putus | **Stonequake**: lantai retak, drum dirakit batu demi batu | **Ringfall**: gravitasi hilang, planet terbit di belakang panggung |
| Sax | Masuk sambil melompat berayun, nada lolos dari celah | **Golden Hour**: matahari terbit di belakang kotak | **Jade Serpent**: naga giok keluar dan melingkari panggung |
| Biola | Turun pelan dalam cahaya, tali terlepas satu per satu | **Thornrose**: sulur dan mawar, lalu kuncup raksasa mekar | **Halcyon**: kotaknya terbang dengan sayap emas |
| Mic | Meluncur masuk, melompat, menggelincir, tutupnya bergetar | **Siren Call**: laut naik dari kotak, kerang raksasa terbuka | **Eclipse**: semua lampu tertelan, lalu gerhana |

## Berkas

| Berkas | Isi |
|---|---|
| `timeline.py` | Waktu semua kejadian, dalam frame. Dipakai gambar dan suara |
| `kit.py` | Alat: keyframe, bahan yang menyala, percikan, debu, lampu, kamera, warna akhir |
| `stage.py` | Encore Stage sebagai set film: lampu sorot, tirai, papan ENCORE, penonton |
| `cases.py`, `cover.py` | Enam kotak dan cara membuka kuncinya; `cover.py` khusus kain drum |
| `prizes.py`, `prizes_b.py`, `prizes_c.py` | Dua belas akhir, dan bagian yang sama untuk semuanya |
| `aura.py` | Gerak aura, sama dengan di game (`client/world/CaseAura.luau`) |
| `build.py` | Membuat berkas `.blend`. Berhenti dengan galat kalau ada bagian kotak atau lampunya yang tertinggal di adegan akhir |
| `same.py` | Memeriksa bahwa kedua film dari satu kotak sama persis sampai gembok memilih |
| `render.py` | Merender frame |
| `sound.py` | Suara, seluruhnya disintesis |
| `film.py` | Menggabungkan gambar dan suara; `--reel` untuk video gabungan |
| `check.py` | Mengukur kilatan cahaya dan kedipan di setiap frame |
| `sheet.py` | Lembar kontak dari frame |

## Mengubah satu film

Buka berkas `.blend` di Blender 4.2 dan tekan spasi. Berkasnya terbuka lewat kamera dengan cahaya menyala; tunggu sebentar di awal selagi Blender menyiapkannya. Kalau tampilannya bukan lewat kamera, tekan `0` di numpad; kalau cahayanya tidak ada, tekan `Z` lalu pilih *Rendered*. Kameranya berganti sendiri di setiap adegan, dan putarannya di sana lebih lambat daripada videonya. Semua gerak berupa keyframe biasa. Kalau yang diubah skripnya, contohnya untuk `forgefire`:

```powershell
$blender = "D:\Tools\blender-4.2\blender-4.2.23-windows-x64\blender.exe"
cd art\blender\encore\openings
& $blender -b --factory-startup --python-exit-code 1 --python build.py -- ..\..\..\openings\blend forgefire
# lihat dulu dalam ukuran kecil, setiap frame ke-10
& $blender -b --python-exit-code 1 --python render.py -- ..\..\..\openings\blend _coba forgefire --size 640x360 --samples 6 --every 10
python sheet.py _coba\forgefire coba.jpg
# ukuran penuh, lalu gabungkan
& $blender -b --python-exit-code 1 --python render.py -- ..\..\..\openings\blend _frame forgefire --force
python sound.py _suara forgefire
python film.py _frame _suara ..\..\..\openings forgefire
```

- Film Mythic memakai 149 frame pertama dari film Legend kotak yang sama. Kalau `cases.py` atau `kit.py` berubah, buat dan render ulang keduanya, lalu jalankan `same.py`: perbedaan sekecil apa pun di bagian itu bisa membocorkan hasilnya sebelum gembok memilih.
- Dua proses sejajar (`--part 0/2` dan `--part 1/2`) sudah memenuhi kartu grafis laptop ini. Empat proses malah jauh lebih lambat. Kalau Roblox Studio ikut terbuka, pakai satu proses saja: memorinya tidak cukup untuk dua. Render yang terhenti melanjutkan dari frame terakhir kalau perintahnya dijalankan lagi tanpa `--force`. Kedua belas film butuh sekitar 80 menit.
- Python perlu `numpy`, `scipy`, `pillow`, `opencv-python`, dan `imageio-ffmpeg`.

## Aman untuk mata

Game ini dimainkan anak-anak, jadi `check.py` menolak film dengan lebih dari tiga kilatan per detik di lebih dari seperempat layar (batas siaran ITU-R BT.1702). Jalankan setiap kali ada cahaya yang diubah: `python check.py _frame`.

## Memakainya di Roblox

Aturan `VideoFrame` (create.roblox.com/docs/ui/video-frames, dibaca 25 Des 2026): satu unggahan 2.000 Robux, paling lama 5 menit, paling besar 4096 × 2160, pengunggah berumur 13+ dengan ID terverifikasi. Karena itu semua film juga digabung dalam `encore_openings_reel.mp4`: setiap film mulai di kelipatan 14 detik, sehingga cukup **satu** unggahan dan game melompat dengan `TimePosition`. Sesudah film selesai, gambar terakhirnya ditahan sampai 0,3 detik sebelum film berikutnya, jadi tidak ada kedipan kalau game berhenti sedikit terlambat.

| Mulai | Film | Mulai | Film |
|---|---|---|---|
| 0 | Forgefire | 84 | Golden Hour |
| 14 | Stormsplit | 98 | Jade Serpent |
| 28 | Frostkeys | 112 | Thornrose |
| 42 | Prismatica | 126 | Halcyon |
| 56 | Stonequake | 140 | Siren Call |
| 70 | Ringfall | 154 | Eclipse |

Nama alat sengaja tidak tertulis di gambar, karena masih nama kerja (D56) dan game menulisnya sendiri di atas video.

Pemutarnya di game sudah ada (D65): `src/client/ui/CaseFilm.luau`. Urutan, panjang film, dan nomor videonya di `src/shared/config/caseFilms.luau`; `tests/CaseFilms.spec` gagal kalau urutannya tidak lagi sama dengan `timeline.py` dan `film.py`.
