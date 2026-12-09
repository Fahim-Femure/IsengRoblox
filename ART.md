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

### 2.1 Tingkat visual per studio (D8)

Makin mahal alat, makin bercahaya. Tingkat visual = tahap studio (GDD 5.2).

| Tier | Studio | Bahan dan kesan | Efek |
|---|---|---|---|
| T1 | Garage Booth | bekas, kayu kusam, lakban, cat terkelupas | tanpa efek |
| T2 | Practice Room | bersih, cat polos, plastik | tanpa efek |
| T3 | Band Room | aksen krom, lampu indikator | LED indikator kecil menyala |
| T4 | Recording Studio | trim LED pada badan, finishing mengilap | glow lembut (Neon) + cahaya redup |
| T5 | Pro Studio | bahan premium, garis neon penuh | glow berdenyut + partikel |

Aturan:
- **Bagian yang menyala adalah mesh terpisah** (`SM_<...>_Glow`) bermaterial Neon, menempel di badan. Badan tetap memakai `MAT_Palette`.
- **Warna efek** diambil dari palet glow tersendiri. Warna itu tidak boleh sama dengan warna konektor port (§4).
- **Kabel menyala** saat sinyal mengalir, terangnya mengikuti `pathScore`. Efek ini diatur kode, tidak perlu dimodelkan.
- **Batas performa:** jumlah sumber cahaya dan emitter partikel per ruangan dibatasi lewat config. Ada mode kualitas rendah yang mematikan partikel dan cahaya, dan hanya menyisakan Neon.
- Efek di T5 harus tetap lulus uji siluet (§6) dengan efek dimatikan.

### 2.2 Bentuk gitar (D8)

| Arketipe | Badan | Catatan |
|---|---|---|
| S-style | double-cut, lekuk simetris | headstock orisinal |
| T-style | single-cut ramping, tepi datar | headstock orisinal |
| LP-style | single-cut tebal, puncak melengkung | headstock orisinal, bukan bentuk "open book" |

- Headstock wajib desain sendiri untuk semua arketipe.
- Hindari bentuk Flying V, Explorer, dan SG, atau ubah sampai jelas berbeda.
- Nama model nyata tidak dipakai. Nama model memakai nama sendiri di bawah merek fiktif (§2.3).

### 2.3 Merek fiktif (D8)

Merek orisinal dan bertingkat. **Bukan plesetan merek nyata.** Nama di bawah ini contoh awal, final ditentukan pemilik.

| Tier | Contoh merek |
|---|---|
| T1–T2 | Rustline, Kettle Audio |
| T3 | Bluefret, Ohmwerk Amps |
| T4–T5 | Aurora Strings, Solstice Pro |

- Hindari akhiran atau unsur yang identik dengan merek nyata (misalnya "-caster").
- Sebelum dipakai, cari nama itu di internet untuk memastikan bukan merek alat musik yang sudah ada.
- Logo merek dibuat sederhana dan orisinal, dan boleh dipakai untuk kosmetik dan koleksi.

### 2.4 Grade alat band istimewa (D16)

Grade alat band (GDD 16.0) **terpisah** dari tier studio T1–T5. Tier menunjukkan tahap studio; grade menunjukkan kelangkaan.

| Grade | Bentuk | Glow | Kostum anggota band |
|---|---|---|---|
| Rare | arketipe dasar (§2.2), finishing warna band + 1 aksen | tidak ada | kit kostum bersama: ganti warna, aksesori, rambut |
| Epic | arketipe + 1 detail bentuk unik | 1 mesh `_Glow` | semi-unik: 1 bagian kostum khusus per anggota |
| Legendary | bentuk khas band (D14) | 1–2 mesh glow + denyut/partikel | unik |
| Mythical | sepenuhnya unik | multi-mesh beranimasi + partikel + pajangan khusus | unik |

- Semua grade wajib lulus uji siluet dengan efek mati. Alat Epic ke atas harus terbedakan dari alat T5 biasa.
- Penamaan mesh: `SM_<Kategori>_<Grade>_<BandId>`, contoh `SM_Guitar_Rare_<BandId>`, `SM_Guitar_Epic_<BandId>`, `SM_Guitar_Mythic_<BandId>`. Alat Legendary tetap memakai `_Legend_` (D14).
- Warna grade (UI dan aksen pajangan) harus berbeda dari warna port (§4). Nilai hex ditetapkan sesi desain 2D lalu dicatat di DECISIONS.

## 3. Anggaran segitiga

| Kelas | Contoh | Target |
|---|---|---|
| Kecil | mic, kepala colokan | 200–800 |
| Sedang | gitar, power strip, stand | 400–1.200 |
| Besar | amp, mixer | 800–2.000 |
| Ruangan | dinding, lantai, pintu, panel akustik | serendah mungkin, modular |

## 4. Port dan kabel

- **Port tidak dimodelkan.** Game memunculkan part port dengan warna + bentuk per `ConnectorType`, supaya aksesibilitasnya konsisten dan diatur dari satu tempat.
- Warna dan bentuk konektor (nilai awal; nanti dipindah ke config pada PLAN langkah 9):

  | Konektor | Warna | Hex | Bentuk penanda |
  |---|---|---|---|
  | XLR | kuning | `#FFC83D` | lingkaran |
  | TS_QUARTER | hijau | `#3DBE5A` | segitiga |
  | TRS_QUARTER | biru tua | `#2A3FA8` | belah ketupat |
  | SPEAKER | merah | `#E0453A` | kotak |
  | POWER | arang | `#2B2B2B` + ikon petir putih | segi enam |

  Warna-warna ini sengaja di luar rentang hue palet glow (krem, cyan, ungu, pink: G00–G03 di `art/concept/palette/`). Power tidak memakai putih, karena terlalu dekat dengan glow krem G00. Bentuk penanda memastikan konektor tetap terbedakan bagi pemain buta warna.
- **Setiap penanda port diberi cincin luar terang** `#FAF6EF`, supaya tetap terlihat di badan alat yang gelap. Contohnya penanda POWER `#2B2B2B` di atas badan amp `#2B2A2E`, yang hampir hilang tanpa cincin. Cincin ini diatur kode, bukan dimodelkan (PLAN langkah 9).
- Di Blender, letakkan **empty** bernama `PORT_<portId>` di posisi colokan. `portId` sama dengan id di `src/shared/config/devices.luau`. Sumbu Z empty menghadap keluar dari panel.
- Offset empty terhadap pivot dibaca lewat Blender MCP lalu disalin ke config. Empty tidak ikut diexport.
- Modelkan hanya **area panel datar** tempat port akan muncul.
- **Kabel tidak dimodelkan** (digambar klien dari data, GDD 12.5). Yang dimodelkan hanya kepala colokan: XLR, TS, TRS, power.

## 5. Penamaan dan struktur

- Mesh: `SM_<Kategori>_<Varian>`, contoh `SM_Mic_Dynamic`, `SM_Amp_Basic`, `SM_Mixer_4ch`, `SM_Plug_XLR`.
- Varian tier: akhiran `_T1`–`_T5`, contoh `SM_Guitar_SStyle_T3`. Bagian glow: `SM_Guitar_SStyle_T4_Glow`. Satu MeshPart hanya punya satu `Color`, jadi glow berwarna lebih dari satu dipecah menjadi beberapa mesh bernomor: `_Glow`, `_Glow2`, `_Glow3`, dan seterusnya. Satu mesh glow memakai satu warna palet glow.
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
