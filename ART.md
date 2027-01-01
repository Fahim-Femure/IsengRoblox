# ART — Standar aset 3D (Blender → Roblox)

Status: v0.2, 2026-12-09. Keputusan pendukung: `DECISIONS.md` D7, D8, D9, D10. Daftar aset M1–M3: D11.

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
- **Tier minimum (D11):** alat baru dibuat mulai dari tier tahap studio tempat ia pertama muncul (GDD 5.2) sampai T5. Contoh: mixer 8ch (Band Room) = T3–T5, patch panel (Pro Studio) = T5 saja. Alat M0–M1 di §7.1 tetap punya T1–T5 (D10).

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

| Grade | Alat | Cahaya | Orangnya |
|---|---|---|---|
| Rare | arketipe dasar (§2.2) dengan warna dan tanda khas band | tidak ada | kostum dari tempat asal band |
| Epic | arketipe + 1 detail bentuk unik | satu cahaya hidup | sama, dengan bagian yang bergerak |
| Legendary | bentuk khas band (D14) | dua warna, berdenyut atau memercik | siluet lebih besar, satu benda besar yang bergerak |
| Mythical | sepenuhnya unik | tiga warna, hampir semuanya bergerak, pajangan khusus di kolam | sama, dan dikitari tetes cahaya |

- Semua grade wajib lulus uji siluet dengan efek mati. Alat Epic ke atas harus terbedakan dari alat T5 biasa.
- Penamaan mesh: `SM_<Kategori>_<Grade>_<BandId>`, contoh `SM_Guitar_Rare_<BandId>`, `SM_Guitar_Epic_<BandId>`, `SM_Guitar_Mythic_<BandId>`. Alat Legendary tetap memakai `_Legend_` (D14).
- Warna grade (UI dan aksen pajangan) harus berbeda dari warna port (§4). Nilai hex ditetapkan sesi desain 2D lalu dicatat di DECISIONS.
- **Semua band istimewa** (D75, D76) dibuat dari Part Roblox, bukan mesh. Setiap orang punya wajah, ukuran badan, dan bentuk kepala sendiri. Aturan dan batas jumlah part-nya di `art/bands/README.md`. Model Blender di cabang `art-3d-blender` untuk band tidak dipakai lagi.

## 3. Anggaran segitiga

| Kelas | Contoh | Target |
|---|---|---|
| Kecil | mic, kepala colokan | 200–800 |
| Sedang | gitar, power strip, stand | 400–1.200 |
| Besar | amp, mixer | 800–2.000 |
| Ruangan | dinding, lantai, pintu, panel akustik | serendah mungkin, modular |

## 4. Port dan kabel

> **Sejak D54 (25 Des 2026)** penanda bentuk di bawah ini tidak dipakai lagi. Colokan dibuat menyerupai aslinya oleh `src/server/lib/Sockets.luau`: XLR berpin tiga (keluar) atau berlubang tiga (masuk), jack dengan mur logam (TRS punya cincin kedua), kunci putar speaker, lubang daya, dan stopkontak bulat. Cincin tipis di sekelilingnya tetap memakai warna konektor (`config/portStyles`). Kepala kabel digambar `src/client/world/CableMesh.luau`.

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

## 7. Daftar aset per milestone

Sumber: GDD 3.3, 4.1, 5.2, 5.3, 6, 8, 10 dan ROADMAP M1–M4. Nama mesh di sini adalah usulan; nama final ditetapkan saat lembar konsepnya dibuat. Klien biasa memakai 40 desain NPC (D28, `art/concept/common/`): figur R15 + kit kostum bersama, warna kulit netral, wajah sederhana. Kabel juga tidak dimodelkan (§4).

Setiap alat butuh lembar orthografik (geometri dasar) dan lembar tier mulai dari tier minimumnya sampai T5 (§2.1, D11). Tier minimum tertulis di kolom **Tier**.

### 7.1 Komponen awal (M0–M1) — konsep 2D disetujui (D10)

1. `SM_Mic_Dynamic` + `SM_MicStand`
2. Gitar listrik, 3 arketipe (D8): `SM_Guitar_SStyle`, `SM_Guitar_TStyle`, `SM_Guitar_LPStyle`
3. `SM_Amp_Basic`
4. `SM_Mixer_4ch`
5. `SM_PowerStrip_4`
6. `SM_Plug_XLR`, `SM_Plug_TS`, `SM_Plug_TRS`, `SM_Plug_Power`
7. Ruangan Garage Booth: dinding modular, lantai, pintu, panel akustik

### 7.2 Tambahan M1 (vertical slice) — belum ada konsep

| Aset | Tier | Alasan (sumber) |
|---|---|---|
| `SM_Mixer_2ch` (mixer sangat kecil) | T1 | alat Garage Booth (GDD 5.2) |
| `SM_Speaker_Small` (speaker aktif: input `TRS_QUARTER` LINE + power) | T1 | tujuan `main_out` mixer sebelum ada monitor (D11) |
| `SM_Guitar_Acoustic` | T1 | alat wajib Solo Acoustic (GDD 4.1) |
| `SM_Rack_Slot` (rak/slot alat, mixer, power, dekorasi) | T1 | struktur studio (GDD 5.1) |
| Ruangan Practice Room: modul dinding/lantai/pintu | T2 | studio tahap 2 (ROADMAP M1) |
| Dekorasi dasar: poster, karpet, lampu | T1 | `environmentFit` dan slot dekorasi (GDD 4.2, 5.1) |
| Penanda klien (titik antre, area duduk/bermain) | — | antrean klien (GDD 4.3) |

Archetype M1: Solo Acoustic, Podcast Duo, Garage Duo (D11). Ketiganya cukup dengan alat §7.1 + §7.2 dan mixer 4ch.

### 7.3 M2 (alpha) — belum ada konsep

Dipangkas oleh D38 (K5): `SM_DIBox`, `SM_Pedal`, `SM_Preamp`, `SM_Headphones`, dan `SM_AudioInterface` tidak dibuat di M2. `SM_Monitor` berupa speaker aktif. Urutan pengerjaan: `PLAN_M2.md` §6.

**Alat per tahap studio (GDD 5.2):**

| Studio (tier minimum) | Aset |
|---|---|
| Band Room (T3) | `SM_DrumKit`, `SM_Bass`, `SM_Mixer_8ch`, `SM_PowerStrip_6` (kapasitas lebih besar) |
| Recording Studio (T4) | `SM_AudioInterface`, `SM_Monitor` (speaker monitor, konektor `SPEAKER`), panel akustik lanjutan (bass trap, diffuser) |
| Pro Studio (T5) | `SM_Mixer_16ch`, `SM_PatchPanel`, perabot ruang kontrol (meja konsol, kaca pemisah) |

**Alat penengah sinyal (GDD 3.3):** `SM_DIBox`, `SM_Pedal`, `SM_Preamp`, `SM_Headphones` (TRS). Tier minimum ditentukan saat alat itu dimasukkan ke tahap studio.

**Alat khas spesialisasi dan archetype (GDD 4.1, 5.3):**

| Aset | Dipakai oleh |
|---|---|
| `SM_Mic_Condenser` | Akustik/Jazz |
| `SM_Mic_Broadcast` (+ lengan mic meja) | Podcast/Voice |
| `SM_Keyboard` | Cover Band, Pop Group |
| `SM_BackingPlayer` (pemutar backing track, keluaran `LINE`) | Pop Group (D11) |
| `SM_Piano` | Jazz Quartet |
| `SM_Synth`, `SM_Controller` | Synth Duo, Elektronik |

**Ruangan:** Band Room, Recording Studio, Pro Studio + ruang kontrol (modul dinding/lantai/pintu per tier).

Tier minimum alat spesialisasi mengikuti tahap studio tempat spesialisasi itu dibuka; ditetapkan saat lembarnya dibuat.

**Tambahan uji siluet (§6):** speaker kecil, speaker monitor, amp, dan power strip berdampingan; drum kit; keyboard vs synth vs controller; piano; pemutar backing track.

### 7.4 M3 (prestige dan monetisasi) — belum ada konsep

- **Tema kota (GDD 6):** Kota Rock, Kota Jazz, Kota Elektronik, Kota Pop. Minimal 2 di M3 (ROADMAP). Isi per kota: modul ruangan bertema, dekorasi khas, eksterior plot.
- **VIP Studio Skin** (GDD 8.1): tema ruangan premium.
- **Kosmetik (GDD 8.3):** poster, lampu panggung, skin alat, tema ruangan. Skin alat memakai mesh yang sama; hanya warna/glow yang berubah.
- **Logo merek fiktif** (§2.3), sederhana, untuk kosmetik dan koleksi.

### 7.5 Aset 2D dan UI (M1–M4)

Bukan model 3D, tetapi perlu dirancang dengan palet yang sama:
- HUD: cash, reputasi, tombol antrean, toko, quest (GDD 10.1).
- Panel klien dan panel studio (indikator kualitas sinyal, daftar masalah).
- Ikon item toko untuk setiap alat dan tier.
- Ikon archetype klien (8) dan spesialisasi (4).
- Ikon kode penyebab (`CONNECTOR_MISMATCH`, `LEVEL_MISMATCH`, `NO_POWER`, …) dan penanda port (§4).
- Ikon game pass dan developer product (GDD 8).
- Halaman game: ikon dan thumbnail (ROADMAP M4).

### 7.6 Keputusan atas pertanyaan terbuka (D11)

1. **Punk Trio** pindah ke M2. Archetype ketiga M1 adalah **Garage Duo** (gitar listrik + 1 mic vokal, 2 channel), memakai alat yang sudah ada.
2. **Tier alat tahap atas:** mulai dari tier tahapnya sampai T5 (§2.1).
3. **"backing" pada Pop Group** = pemutar backing track (`SM_BackingPlayer`, satu sumber `LINE`).
4. **Output M0–M1:** `main_out` mixer menuju `SM_Speaker_Small`, speaker aktif dengan input `TRS_QUARTER` LINE + power (koreksi D11: bukan konektor `SPEAKER`).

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
