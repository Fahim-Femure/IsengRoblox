# Konsep 2D aset

Lembar konsep sebelum pemodelan Blender. Standar: `ART.md`. Tugas: `HANDOFF_ART2D.md`.

- **Figma (tempat review):** https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow
- **Sumber kebenaran ukuran:** `_tools/gen.mjs`. Setiap aset ditulis sebagai daftar primitif 3D low-poly
  (kotak, silinder, bola faset, balok). Semua tampilan (depan, belakang, kiri, kanan, atas, 3/4, siluet)
  diproyeksikan dari model yang sama, jadi ukuran di gambar = ukuran di Blender. Daftar primitif ini
  sekaligus menjadi acuan blockout.

## Status

| Lembar | File | Status |
|---|---|---|
| Palet `T_Palette_512` | `palette/` | disetujui (D9), di Figma |
| Palet glow (mesh `_Glow`, Neon) | `palette/glow_palette.svg` | disetujui (D9), di Figma |
| `SM_Mic_Dynamic` (orthografik + tier T1/T5) | `SM_Mic_Dynamic/` | disetujui (D9), di Figma |
| `SM_Amp_Basic` (orthografik + tier T1/T5) | `SM_Amp_Basic/` | disetujui (D9), di Figma |
| `SM_MicStand` | `SM_MicStand/` | disetujui (D10), di Figma |
| `SM_PowerStrip_4` | `SM_PowerStrip_4/` | disetujui (D10), di Figma |
| `SM_Guitar_SStyle / TStyle / LPStyle` | `SM_Guitar_*/` | disetujui (D10), di Figma |
| `SM_Mixer_4ch` | `SM_Mixer_4ch/` | disetujui (D10), di Figma |
| Kepala colokan (`XLR / TS / TRS / Power`) | `SM_Plug/SM_Plug_sheet.svg` | disetujui (D10), di Figma |
| Ruangan Garage Booth (modul + rakitan + denah) | `Room_GarageBooth/` | disetujui (D10), di Figma |
| Tier T1–T5 untuk 8 alat | `tiers/*.svg` | disetujui (D10), di Figma |
| Uji siluet final (semua alat + T5 efek mati) | `silhouette/silhouette_final.svg` | disetujui (D10), di Figma (menggantikan `silhouette_styletile.svg`) |

Lembar orthografik = geometri dasar (T2). Tier T1–T4 mengubah warna, detail permukaan, dan trim LED; T5 bergaya sci-fi dan boleh mengubah bentuk selama posisi port tetap dan siluet dengan efek mati tetap terbaca (`ART.md` §2.1, §6, D9, D10).

Semua lembar konsep 2D untuk komponen awal M0–M1 (`ART.md` §7.1) sudah disetujui dan siap dipakai sebagai acuan pemodelan Blender setelah gerbang M0 lulus.

### Aset M1 tambahan (`ART.md` §7.2, D11, D12)

| Lembar | File | Status |
|---|---|---|
| `SM_Mixer_2ch` (Garage Booth, tanpa fader) | `SM_Mixer_2ch/`, `tiers/SM_Mixer_2ch_tiers.svg` | disetujui (D12), di Figma |
| `SM_Speaker_Small` (speaker aktif, TRS LINE + power) | `SM_Speaker_Small/`, `tiers/SM_Speaker_Small_tiers.svg` | disetujui (D12), di Figma |
| `SM_Guitar_Acoustic` | `SM_Guitar_Acoustic/`, `tiers/SM_Guitar_Acoustic_tiers.svg` | disetujui (D12), di Figma |
| `SM_Rack_Slot` (meja rak: slot mixer + slot power) | `SM_Rack_Slot/`, `tiers/SM_Rack_Slot_tiers.svg` | disetujui (D12), di Figma |
| Ruangan Practice Room (T2, 16 × 12 stud) | `Room_PracticeRoom/` | disetujui (D12), di Figma |
| Dekorasi dasar (poster, karpet, lampu lantai) | `Decor_Basic/` | disetujui (D12), di Figma |
| Uji siluet aset M1 (berdampingan dengan amp, power strip, mixer 4ch) | `silhouette/silhouette_m1.svg` | disetujui (D12), di Figma |

Penanda klien (titik antre, area duduk) belum digambar: bentuknya bergantung pada UI antrean (M1).

## Membuat ulang

```powershell
node art/concept/_tools/gen.mjs
```

Perintah ini menulis semua SVG di folder ini.

**Impor ke Figma:** cara termudah adalah tool Figma MCP `upload_assets`. Minta URL unggah, lalu kirim tiap file `.svg` dengan `curl -F "file=@<file>.svg;type=image/svg+xml" <submitUrl>`. Isi SVG tidak lewat konteks agen, dan hasilnya frame dengan teks yang bisa diedit. Setelah itu, nama dan posisi frame diatur dengan `use_figma`. Versi lama dipindah ke halaman **Arsip (versi lama)**, bukan dihapus. Cara lama (`node art/concept/_tools/figma_calls.mjs`, skrip per sel di `_tools/build/`) masih ada, tetapi jauh lebih mahal.

## Konvensi

- Sumbu: X = lebar (kanan +), Y = tinggi, Z = kedalaman (depan +). 1 unit = 1 stud = 28 cm.
- Pivot: tengah bawah (ART.md §5).
- Port: titik oranye + label `PORT_<id>` dan jenis konektor dari `src/shared/config/devices.luau`
  (cabang `m0-signal-prototype`). Bentuk/warna port dibuat kode, bukan bagian model.
- Figur pembanding: proporsi blok ±5 stud. Tinggi avatar sebenarnya belum diverifikasi; cek di Studio.
- `T_Palette_512.svg` adalah tata letak tekstur. PNG dibuat saat tahap Blender.

## Band legendaris (GDD 16, D13) — konsep M3, tanpa Blender

Halaman Figma: **Band legendaris (M3)**. Cek nama: `legendary/NAME_CHECK.md`.

| Lembar | File | Status |
|---|---|---|
| Copper Howl (Rock): kartu identitas, anggota, gitar legendaris, tier Legendary, uji siluet | `legendary/copper-howl/` | disetujui (D14) |
| Pajangan luar studio (semua band, aksen 4 warna) | `legendary/SM_Display_Pedestal_sheet.svg` | disetujui (D14, aksen 4 band D15) |
| Lantern Quarter (Jazz): mic lentera legendaris | `legendary/lantern-quarter/` | disetujui (D15) |
| Neon Abacus (Elektronik): synth abakus legendaris | `legendary/neon-abacus/` | disetujui (D15) |
| Starling Avenue (Pop): gitar sayap legendaris (S-style) | `legendary/starling-avenue/` | disetujui (D15) |

## Band istimewa per grade (GDD 16.0, ART.md §2.4, D16)

Halaman Figma: **Band istimewa — grade (M3/M5)**.

| Lembar | File | Status |
|---|---|---|
| Sistem grade: warna, label, alat di 4 grade (Gate 1) | `special/grade-system/grade_system.svg` | disetujui (D17) |
| Kit kostum bersama anggota Rare (Gate 2) | `special/grade-system/rare_costume_kit.svg` | disetujui (D17) |
| Mythical: 3 opsi konsep ringan (Gate 3) | `special/mythic/mythic_options.svg` | dipilih: Tidebell (efek dibuat lebih mewah) |
| Mythical Tidebell: identitas, anggota, lira (ortho + port), storyboard efek, pajangan khusus, uji siluet | `special/mythic/tidebell/` | disetujui (D18) |
| Roster 35 band Rare + Epic (Gate 4) | `special/roster/` (`ROSTER.md`, `roster_35.svg`) | disetujui (D19) |
| Gelombang M3: 4 Epic + 8 Rare (identitas, anggota, alat ortho + port, efek Epic, uji siluet) | `special/epic/`, `special/rare/` | disetujui (D20) |

## Peta (MAP.md, D21)

Halaman Figma: **Peta (denah 2D)**.

| Lembar | File | Status |
|---|---|---|
| Denah satu plot (G1) | `map/plot_plan.svg` | disetujui (D22) |
| Denah server: 6 plot + area bersama (G2) | `map/server_plan.svg` | disetujui (D22) |
| Diagram alur: pemain, klien NPC, band istimewa (G2) | `map/flows.svg` | disetujui (D22) |
| Tampak depan fasad T1/T5, pajangan kosong & terisi (G3) | `map/facades.svg` | disetujui pemilik (G3) |
| Moodboard 4 kota (G3) | `map/city_moodboard.svg` | disetujui pemilik (G3) |

## Gedung studio 5 lantai (MAP.md 7, D23) — dibatalkan (D24)

Halaman Figma: **Gedung studio (5 lantai) — dibatalkan D24**. Disimpan sebagai arsip.

| Lembar | File | Status |
|---|---|---|
| Konsep 5 lantai: depan + 3/4, siang + malam (P1) | `map/building/building_5f_concept.svg` | dibatalkan (D24) |
| Fasad per lantai (P1) | `map/building/building_floor_facades.svg` | dibatalkan (D24) |

## Plot melebar satu lantai (MAP.md 7, D24)

Halaman Figma: **Plot melebar (D24)**.

| Lembar | File | Status |
|---|---|---|
| Denah plot penuh tahap 5 + legenda + tabel ukuran (R1) | `map/expand/plot_expand_plan.svg` | disetujui pemilik (R1) |
| 5 tahap pertumbuhan + tampak 3/4 tahap 1, 3, 5 (R1) | `map/expand/plot_expand_stages.svg` | disetujui pemilik (R1); R2 menambah lampu taman |
| Kamera & POV: potongan samping, pembingkaian HP, aturan POV (R1) | `map/expand/plot_expand_pov.svg` | disetujui pemilik (R1) |
| Denah server baru: 6 plot 260 × 88 + area bersama (R2) | `map/expand/server_plan_expand.svg` | disetujui (D25) |
| Tampak malam tahap 5 + fasad studio per tier (R2) | `map/expand/plot_expand_night_facades.svg` | disetujui (D25) |

## Music Store (`HANDOFF_MUSIC_STORE.md`, D36)

Halaman Figma: **Music Store**. Sumber: `STORE*` dan `store*` di `_tools/gen.mjs`.

| Lembar | File | Status |
|---|---|---|
| Denah lahan 64 × 64 dan toko, letak di server | `music-store/store_plan.svg` | disetujui pemilik |
| Tampak luar 3/4 siang | `music-store/store_exterior.svg` | disetujui pemilik |
| Tampak depan, samping, malam; interior; perabot; tabel mesh | `music-store/store_views.svg`, `store_interior.svg`, `store_furniture.svg`, `store_mesh_table.svg` | disetujui pemilik |
| UI: keadaan, 16 layar, alur | `music-store/store_ui_states.svg`, `ui/`, `store_flow.svg` | disetujui pemilik |

Ringkasan untuk sesi utama: `music-store/README.md`.

## M2 — Band Room (`HANDOFF_ART2D_M2.md`, gelombang B)

Halaman Figma: **M2 — Band Room**. Tier mulai dari T3 (D11).

| Lembar | File | Status |
|---|---|---|
| `SM_DrumKit` (orthografik + tier T3–T5) | `SM_DrumKit/` | menunggu pemilik (gerbang 1) |
| `SM_Bass` (orthografik + tier T3–T5) | `SM_Bass/` | menunggu pemilik (gerbang 1) |
| Uji siluet: bass vs tiga gitar, drum kit | `silhouette/silhouette_m2.svg` | menunggu pemilik (gerbang 1) |
| `SM_Keyboard`, `SM_Mixer_8ch`, `SM_PowerStrip_6`, ruangan Band Room | — | belum dibuat (setelah gerbang 1) |
