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
| Palet `T_Palette_512` | `palette/` | style tile, menunggu persetujuan |
| `SM_Mic_Dynamic` | `SM_Mic_Dynamic/` | style tile, menunggu persetujuan |
| `SM_Amp_Basic` | `SM_Amp_Basic/` | style tile, menunggu persetujuan |
| Uji siluet (mic+stand, amp, power strip blockout) | `silhouette/` | style tile |
| Palet glow (mesh `_Glow`, Neon) | `palette/glow_palette.svg` | style tile, menunggu persetujuan |
| Tier T1 vs T5: mic, amp | `*/<aset>_tiers.svg` | style tile, menunggu persetujuan |

Lembar orthografik = geometri dasar untuk semua tier (D8, ART.md §2.1). Tier hanya mengubah warna,
detail permukaan, dan mesh glow. Model tier ada di `micDynamic(tier)` dan `ampBasic(tier)`.

Aset lain (stand, gitar, mixer, power strip final, kepala colokan, ruangan) dikerjakan setelah style tile disetujui.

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
