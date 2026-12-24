# Aset 3D (Blender)

Semua desain yang disetujui di Figma, dalam bentuk 3D. Bentuk dan ukurannya diambil langsung dari `art/concept/_tools/gen.mjs`, sumber yang sama dengan lembar Figma, jadi 1 unit di Blender = 1 stud di gambar.

| Folder | Isi |
|---|---|
| `preview/` | gambar semua aset; mulai dari sini untuk menilai (`*_silhouette.jpg` = uji siluet) |
| `devices/`, `plugs/`, `rooms/`, `decor/` | alat T1–T5, kepala colokan, modul ruangan, dekorasi |
| `legendary/`, `epic/`, `rare/`, `mythic/` | alat dan pajangan band istimewa; `members/` = anggota band |
| `common/` | 40 NPC klien |
| `map/`, `scenes/` | studio S1–S5, lobi, lahan; rakitan ruangan dan plot tahap 1–5 (hanya acuan, tidak diekspor) |
| `textures/` | `T_Palette_512` untuk semua aset, `T_Palette_NPC_512` untuk karakter (palet + warna kulit dan wajah) |
| `../export/` | FBX siap impor ke Roblox dan `ports.json` (posisi colokan per alat) |

Jumlah segitiga dan status tiap aset: [REPORT.md](REPORT.md).

## Membuat ulang

Perlu Node dan Blender 3.6. Jalankan dari akar repo:

```
node art/blender/_tools/export_geometry.mjs
blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/build_assets.py -- devices
node art/blender/_tools/write_report.mjs
blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/check_fbx.py
```

Kata setelah `--` adalah kelompok atau potongan nama file; tanpa kata itu semua dibuat. **Pembuatan ulang menimpa file `.blend` dan `.fbx`.** Kalau sebuah aset diedit tangan di Blender, simpan dengan nama lain.

## Impor ke Roblox Studio

Jangan mengimpor 217 FBX satu per satu. Setiap file meminta izin aset ke Roblox, dan lebih dari sekitar 15 permintaan sekali jalan ditolak (`429`). Model yang ditolak **tidak masuk ke Workspace walaupun antrean menampilkan centang hijau**. Pakai paket gabungan:

```
blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/make_packs.py -- D:/Game_Roblox/fbx_import/packs
```

1. Di Studio klik **Import**, lalu pilih semua `PACK_*.fbx` (15 file).
2. Preset `RentTheStudio`: Upload to Roblox mati, Add to Workspace nyala, Set Pivot to Scene Origin nyala, Anchored nyala, Scale Unit = Stud.
3. Setelah selesai, hitung hasilnya: harus ada 217 model aset dan 1.649 MeshPart.
4. Kumpulkan ke folder `Assets` di ReplicatedStorage.

Mesh `_Glow` masuk tanpa warna. Bahan Neon dan warnanya dipasang oleh kode.

## Aturan mesh

- Semua titik UV sebuah muka berada tepat di tengah sel warnanya. Kalau UV disebar di dalam sel, tepi tipis berubah warna dari jauh, karena sel di sebelahnya ikut tercampur di mipmap.

- Badan, tiap warna glow (`_Glow`, `_Glow2`, …), dan bagian yang diwarnai kode (`_Band`, `_Accent`, `_Grade`) adalah mesh terpisah.
- Karakter dipecah menjadi 15 bagian bernama sama dengan rig R15 (`_Head`, `_UpperTorso`, `_LeftUpperArm`, …).
- Tepi keras diberi chamfer kecil selama masih di bawah batas segitiga. Modul ruangan dan peta tidak, supaya sambungannya rapat.
- `PORT_<id>` adalah titik colokan. Titik ini tidak ikut di FBX; posisinya ada di `ports.json` dalam arah Roblox (depan = −Z), dihitung dari pivot tengah bawah.

## Beda dari lembar 2D

Gambar 2D menumpuk bagian sesuai urutan gambar, sehingga bagian yang saling menembus tidak terlihat. Perbaikannya ada di `export_geometry.mjs` dan tidak mengubah desain:
- kepala dipotong setinggi pangkal rambut atau topi (77 karakter);
- badan mixer dibuat selandai panelnya;
- garis neon LP-style T4/T5 dan Copper Howl menempel di tepi badan;
- pinggang rok sedikit dilebarkan (16 rok).
