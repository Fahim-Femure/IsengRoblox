# Suara game

Suara dibuat Stable Audio 3 Small SFX di laptop ini, lalu dipotong, dipilih, dan disusun jadi satu berkas untuk Roblox.
Modelnya ada di `D:/stable-audio/model`, programnya di `D:/stable-audio/app`. Keduanya tidak masuk git.

| Berkas | Isi |
|---|---|
| `prompts.py` | Permintaan untuk setiap suara. Kalimat deskriptif biasa; larangan seperti "no music" membuat hasilnya berdengung |
| `generate.py` | Membuat suara mentah, sekitar 9 detik per suara, dengan prioritas rendah |
| `sheet.py cut` | Memotong dan menyamakan kerasnya |
| `audition.py` | Halaman untuk mendengar dan memilih |
| `picks.json` | Pilihan pemilik |
| `sheet.py build` | Satu berkas untuk diunggah, dan `src/shared/config/soundSheet.luau` |

```
D:/stable-audio/app/.venv/Scripts/python generate.py D:/stable-audio/takes [nama ..]
python sheet.py cut D:/stable-audio/takes D:/stable-audio/cut
python audition.py D:/stable-audio/cut <folder halaman> ../openings/_suara D:/stable-audio/openings
python sheet.py build D:/stable-audio/cut D:/stable-audio/encore_game_sounds.ogg
```

Setelah `build`, unggah berkasnya dan ganti `id` di `soundSheet.luau`: letak suara dan nomor aset harus dari berkas yang sama.
Suara dengan awalan `case_` dipakai trek buka kotak (`art/blender/encore/openings/real.py`).
