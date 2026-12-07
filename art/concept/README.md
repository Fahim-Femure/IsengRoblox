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

Semua lembar konsep 2D untuk komponen awal M0–M1 (`ART.md` §7) sudah disetujui dan siap dipakai sebagai acuan pemodelan Blender setelah gerbang M0 lulus.

## Membuat ulang

```powershell
node art/concept/_tools/gen.mjs
```

```powershell
node art/concept/_tools/figma_calls.mjs
```

Perintah pertama menulis SVG di folder ini. Perintah kedua menyiapkan skrip impor Figma di `_tools/build/` (tidak masuk git).

## Konvensi

- Sumbu: X = lebar (kanan +), Y = tinggi, Z = kedalaman (depan +). 1 unit = 1 stud = 28 cm.
- Pivot: tengah bawah (ART.md §5).
- Port: titik oranye + label `PORT_<id>` dan jenis konektor dari `src/shared/config/devices.luau`
  (cabang `m0-signal-prototype`). Bentuk/warna port dibuat kode, bukan bagian model.
- Figur pembanding: proporsi blok ±5 stud. Tinggi avatar sebenarnya belum diverifikasi; cek di Studio.
- `T_Palette_512.svg` adalah tata letak tekstur. PNG dibuat saat tahap Blender.
