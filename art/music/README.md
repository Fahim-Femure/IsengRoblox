# Lagu klien

Lagu dibuat Stable Audio 3 Small Music di laptop ini, lalu dipotong, dipilih pemilik, dan disusun jadi beberapa berkas untuk Roblox.
Modelnya ada di `D:/stable-audio/model-music`, programnya di `D:/stable-audio/app`. Keduanya tidak masuk git.

| Berkas | Isi |
|---|---|
| `songs.py` | Permintaan untuk setiap lagu: 15 jenis klien dan 23 band istimewa. Tanpa nama band atau lagu nyata |
| `generate.py` | Membuat lagu mentah 40 detik, sekitar 20 detik per lagu, dengan prioritas rendah |
| `pack.py cut` | Mengambil 20,5 detik terbaik dan menyamakan kerasnya |
| `pack.py page` | Halaman untuk mendengar dan memilih |
| `picks.json` | Pilihan pemilik, misalnya `{"punk_trio": "02"}` |
| `pack.py build` | Berkas untuk diunggah, dan `src/shared/config/songs.luau` |
| `pack.py id` | Mengisi nomor aset setelah diunggah |

```
D:/stable-audio/app/.venv/Scripts/python generate.py D:/stable-audio/songs
python pack.py cut D:/stable-audio/songs D:/stable-audio/songs/cut
python pack.py page D:/stable-audio/songs/cut <folder halaman>
python pack.py build D:/stable-audio/songs/cut D:/stable-audio/songs/out
python pack.py id encore_songs_1 <nomor aset>
```

Modelnya perlu dua berkas dari huggingface.co/stabilityai/stable-audio-3-small-music: `model.safetensors` (2,27 GB) dan `model_config.json`.
Pemilik harus masuk dan menyetujui syaratnya di halaman itu. Bagian `t5gemma-b-b-ul2` memakai yang sudah ada di `D:/stable-audio/model`.

Letak lagu dan nomor aset harus dari berkas yang sama. Lagu dengan nomor 0 tidak diputar.
Keras, jarak, dan pengaruh sinyal disetel di `src/shared/config/music.luau`.
