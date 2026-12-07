# ART — Standar aset 3D (Blender → Roblox)

Status: v0.1, 2026-12-07. Keputusan pendukung: `DECISIONS.md` D7.

**Kapan:** model final dibuat **setelah gerbang M0 lulus**. Prototipe M0 memakai blok berwarna. Sebelum itu, yang dikerjakan hanya standar dan satu style tile.

---

## 1. Spesifikasi Roblox (sudah diverifikasi)

Sumber: create.roblox.com/docs, dicek 2026-12-07. Halaman yang dipakai: `art/modeling/specifications`, `art/modeling/export-requirements`, `art/modeling/texture-specifications`, `art/blender`, `physics/units`, `art/modeling/surface-appearance`.

| Hal | Aturan |
|---|---|
| Satuan | Blender: Scene → Units → Unit System = **None**, Rotation = Degrees. 1 unit Blender = 1 stud. 1 stud = 28 cm. |
| Format | `.fbx` (disarankan). glTF juga didukung. |
| Export FBX | Limit to Selected Objects; Path Mode = **Copy** + **Embed Textures**; Apply Scalings = **FBX Unit Scale** (skala lain 1.0); Forward = **Z Forward**; Up = **Y Up**; Bake Animation mati untuk aset statis. |
| Import di Studio | World Forward = Front, World Up = Top, Scale Unit = Stud. |
| Segitiga | Maksimal 20.000 per mesh. |
| Material | **1 material per mesh**, 1 UV set, UV di ruang 0–1 (boleh tumpang tindih). |
| Geometri | Watertight, tanpa backface terbuka, quad bila bisa, tanpa n-gon, punya volume. |
| Tekstur | `.png/.jpg/.tga/.bmp`. Batas resolusi di docs bertentangan (1024 vs 4096), jadi pakai ≤ 1024. |
| PBR (SurfaceAppearance) | color, normal (OpenGL tangent), roughness, metalness, emissive mask. **Tidak dipakai di MVP** (lihat §2). |

Belum terverifikasi: aturan pivot dan collision fidelity. Cek di Studio saat import pertama.

## 2. Gaya: low-poly + satu palet bersama

- **Satu tekstur palet** `T_Palette_512.png` (512×512, grid kotak warna) untuk semua alat dan ruangan. UV tiap mesh diarahkan ke kotak warnanya.
- Alasan: memenuhi aturan 1 material per mesh, satu file tekstur untuk semua (hemat memori mobile), dan ganti warna cukup di satu tempat.
- Warna hangat, kontras jelas untuk layar kecil (GDD 11). Detail kecil cukup dari bentuk, bukan dari tekstur.
- Warna port/konektor **tidak** diambil dari palet ini. Warna dan bentuk port diatur oleh kode (lihat §4).

## 3. Anggaran segitiga

| Kelas | Contoh | Target |
|---|---|---|
| Kecil | mic, kepala colokan | 200–800 |
| Sedang | gitar, power strip, stand | 400–1.200 |
| Besar | amp, mixer | 800–2.000 |
| Ruangan | dinding, lantai, pintu, panel akustik | serendah mungkin, modular |

## 4. Port dan kabel

- **Port tidak dimodelkan.** Game memunculkan part port dengan warna + bentuk per `ConnectorType`, supaya aksesibilitasnya konsisten dan diatur dari satu tempat.
- Di Blender, letakkan **empty** bernama `PORT_<portId>` di posisi colokan. `portId` sama dengan id di `src/shared/config/devices.luau`. Sumbu Z empty menghadap keluar dari panel.
- Offset empty terhadap pivot dibaca lewat Blender MCP lalu disalin ke config. Empty tidak ikut diexport.
- Modelkan hanya **area panel datar** tempat port akan muncul.
- **Kabel tidak dimodelkan** (digambar klien dari data, GDD 12.5). Yang dimodelkan hanya kepala colokan: XLR, TS, TRS, power.

## 5. Penamaan dan struktur

- Mesh: `SM_<Kategori>_<Varian>`, contoh `SM_Mic_Dynamic`, `SM_Amp_Basic`, `SM_Mixer_4ch`, `SM_Plug_XLR`.
- Material: `MAT_Palette`. Tekstur: `T_Palette_512`.
- Collection Blender: `COL_Devices`, `COL_Plugs`, `COL_Room`, `COL_Ref`.
- Pivot: **tengah bawah** untuk alat yang berdiri di lantai atau meja; **ujung belakang** untuk kepala colokan (titik masuk ke port).
- File sumber: `art/blender/<aset>.blend`. Hasil export: `art/export/<aset>.fbx`.

## 6. Uji siluet (wajib per alat)

Setiap alat harus dikenali dari **siluet hitam polos di ukuran kecil** (setara layar HP). Preview berwarna tidak cukup untuk uji ini.

| Alat | Ciri bentuk |
|---|---|
| Mic | kepala bulat di atas stand ramping |
| Amp | kotak dengan pegangan di atas + deretan kenop |
| Mixer | badan miring dengan deretan fader |
| Power strip | panjang dan pipih |
| Gitar | badan lekuk + leher panjang |

Amp, speaker, dan power strip paling mudah tertukar. Uji ketiganya berdampingan.

## 7. Daftar komponen awal (M0–M1)

1. `SM_Mic_Dynamic` + `SM_MicStand`
2. `SM_Guitar_Basic`
3. `SM_Amp_Basic`
4. `SM_Mixer_4ch`
5. `SM_PowerStrip_4`
6. `SM_Plug_XLR`, `SM_Plug_TS`, `SM_Plug_TRS`, `SM_Plug_Power`
7. Ruangan Garage Booth: dinding modular, lantai, pintu, panel akustik

Klien memakai avatar Roblox standar, jadi tidak dimodelkan.

## 8. Alur kerja

1. **Style tile:** mic + amp + palet, lalu render berwarna dan render siluet. Pemilik menyetujui sebelum lanjut.
2. Blockout semua alat, uji siluet berdampingan.
3. Model final, UV ke palet, cek jumlah segitiga.
4. Export FBX, import di Studio, cek skala terhadap avatar dan blok 1 stud.
5. Salin offset `PORT_*` ke config.

Pembagian kerja:
- Claude Code menjalankan langkah 1–5 lewat Blender MCP.
- Pemilik menilai screenshot dan render.
- Antigravity dipakai untuk tugas ringan.

**Prasyarat:** buka Blender, aktifkan addon MCP, klik **Start Server**.
