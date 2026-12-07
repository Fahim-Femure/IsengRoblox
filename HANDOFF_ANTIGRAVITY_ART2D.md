# HANDOFF — Konsep 2D aset (untuk dilanjutkan di Antigravity)

Dokumen ini melanjutkan `HANDOFF_ART2D.md`. Sesi Claude Code sebelumnya sudah membuat hampir semua lembar konsep. Yang tersisa terutama review pemilik, impor ke Figma, dan pencatatan keputusan.

Balas pemilik dalam bahasa Indonesia, langkah demi langkah (pemilik mulai dari nol). Jangan menyentuh `src/` atau `tests/`.

## 1. Lokasi

- **Cabang git:** `art-2d-concepts` (sudah di-rebase ke `main` = `eb7a477`). Commit terakhir: `d411d17`. **Belum di-push.**
- **Worktree:** `D:\Game_Roblox\.claude\worktrees\intelligent-shannon-4aa2d0`. Bisa juga dibuka dari checkout utama dengan `git checkout art-2d-concepts`.
- **Figma:** https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow ("Rent the Studio — Konsep Aset 2D").
- **Sumber kebenaran ukuran:** `art/concept/_tools/gen.mjs`. Setiap aset ditulis sebagai daftar primitif 3D. Semua tampilan diproyeksikan dari model yang sama, jadi ukuran di lembar sama dengan ukuran untuk Blender.
- Baca dulu: `ART.md` (§2.1–2.3, §4, §5, §6), `DECISIONS.md` D7–D9, dan `art/concept/README.md`.

## 2. Status

| Lembar | File SVG di repo | Di Figma | Status pemilik |
|---|---|---|---|
| Palet `T_Palette_512` + palet glow | `palette/` | ya | disetujui (D9) |
| SM_Mic_Dynamic (orthografik) | `SM_Mic_Dynamic/` | ya | disetujui (D9) |
| SM_Amp_Basic (orthografik) | `SM_Amp_Basic/` | ya | disetujui (D9) |
| Tier T1/T5 mic + amp (gaya T5 sci-fi) | `SM_*/*_tiers.svg` | ya | disetujui (D9) |
| SM_MicStand | `SM_MicStand/` | ya | belum direview |
| SM_PowerStrip_4 | `SM_PowerStrip_4/` | ya | belum direview |
| SM_Guitar_SStyle / TStyle / LPStyle | `SM_Guitar_*/` | ya | pemilik bilang "OK" |
| SM_Mixer_4ch | `SM_Mixer_4ch/` | ya | belum direview |
| Kepala colokan XLR / TS / TRS / Power | `SM_Plug/SM_Plug_sheet.svg` | **belum** | belum direview |
| Ruangan Garage Booth (modul + rakitan + denah) | `Room_GarageBooth/` | **belum** | belum direview |
| Tier T1–T5 untuk 8 alat | `tiers/*.svg` | **belum** | belum direview |
| Uji siluet final (semua alat + T5 efek mati) | `silhouette/silhouette_final.svg` | **belum** | belum direview |

Lembar siluet lama (`silhouette/silhouette_styletile.svg`) masih memakai power strip versi blockout. Lembar final menggantikannya.

## 3. Tugas berikutnya (berurutan)

1. **Periksa SVG yang belum di Figma.** Buka file-file di atas di browser atau VS Code (preview SVG). Cari bentuk yang aneh atau urutan gambar yang salah (bagian depan tertutup bagian belakang).
2. **Masukkan ke Figma.** Cara paling mudah untuk pemilik: di Figma, pilih **File → Import** (atau seret file `.svg` ke kanvas), lalu letakkan di kolom kosong. Bagian teks tetap bisa diedit.
   - Alternatif lewat Figma MCP: lihat §5.
3. **Minta review pemilik** untuk semua lembar yang statusnya "belum direview". Catat revisi.
4. **Catat keputusan di `DECISIONS.md` sebagai D10.** Periksa nomor terakhir di `main` dulu, karena sesi utama juga menulis ke sana. Usulan isi D10:
   - Ukuran modul ruangan: grid 4 stud, dinding 4 × 9 × 0,4, pintu 2 × 6, lantai 4 × 4, panel akustik 2 × 2, ruang M0 12 × 12.
   - Kepala colokan: pivot di ujung masuk (y = 0). Pita warna adalah mesh terpisah `_Band` yang diwarnai kode sesuai konektor (warna konektor tidak ada di palet).
   - `PORT_out` gitar ada di ujung bawah badan, sama untuk 3 arketipe (satu config port).
   - Port mixer semuanya di pelat belakang. Soket power strip menghadap atas.
   - Aturan tier per alat: T1 pudar + lakban, T2 = geometri dasar, T3 krom + LED G00, T4 trim LED G01, T5 sci-fi (bentuk berubah, posisi port tetap).
5. **Perbarui `art/concept/README.md`** (tabel status) setelah review.
6. **Push cabang dan buat PR ke `main`**, hanya atas izin pemilik.

## 4. Mengubah lalu membuat ulang lembar

```powershell
node art/concept/_tools/gen.mjs
```

- Semua SVG di `art/concept/` ditulis ulang dari model di `gen.mjs`.
- Model aset ada di fungsi seperti `micDynamic`, `ampBasic`, `micStand`, `powerStrip4`, `guitarS/T/LP`, `mixer4`, `plugXLR`, `plugJack`, `plugPower`, `wallModule`, `doorModule`, `floorTile`, `acousticPanel`, `garageBooth`.
- Varian tier ada di `micTier`, `ampTier`, `standTier`, `powerTier`, `guitarTier`, `mixerTier`.
- Primitif: `box`, `cyl` (sumbu x/y/z), `ball`, `beam`, `slab`, `prism` (garis luar 2D, boleh non-cembung), `prismX`. Bagian glow dibungkus `glow(...)`.
- Satuan: 1 unit = 1 stud = 28 cm. Sumbu: X kanan, Y atas, Z depan. Pivot tengah bawah, kecuali kepala colokan.

**Jebakan yang sudah ditemui:**
- Bagian yang menembus bagian lain tidak punya bidang pemisah, sehingga urutan gambarnya bisa salah. Letakkan bagian tempelan sepenuhnya di luar badan (contoh: garis X neon di amp T5 digeser ke `W + 0.017`). Untuk bagian yang melilit (cincin, lakban), pakai `wrap(...)`.
- Warna konektor port (ART.md §4) tidak boleh dipakai untuk glow. Palet glow G00–G03 sengaja memakai hue lain.

## 5. Figma lewat MCP (opsional)

- Generator potongan 1 (inti renderer + model mic/stand/amp) sudah tersimpan di file Figma: `figma.root.getSharedPluginData("rts", "lib1")`.
- Potongan 2 **belum** tersimpan. Isinya adalah `art/concept/_tools/build/lib2.js`: power strip, gitar, mixer, colokan, ruangan, tier, siluet. Folder `build/` di-gitignore, jadi buat ulang dulu dengan perintah di bawah.

  ```powershell
  node art/concept/_tools/bundle_figma.mjs "[]" "micStandSheet,powerStripSheet,guitarSheet,guitarSheets,GUITAR_COMMON,mixerSheet,paletteParts,powerStripBlockout,guitarOutline"
  ```

  Pisahkan `build/bundle.js` di baris `function powerStrip4`. Bagian sesudahnya (tanpa baris `const JOBS=` dan sesudahnya) adalah `lib2`.
- Cara pakai di `use_figma`:
  1. Simpan isi `lib2` ke `setSharedPluginData("rts", "lib2", …)`. Cara yang dipakai untuk `lib1`: bungkus kodenya dalam `function LIB2(){ … }`, ambil `LIB2.toString()`, lalu potong isi di antara kurung kurawal pertama dan terakhir.
  2. Jalankan:

     ```js
     await new (async()=>{}).constructor(getShared("lib1") + getShared("lib2") + DRIVER)()
     ```

     `DRIVER` memanggil `plugsSheet()`, `roomSheet()`, `tierSheets()`, dan `silhouetteFinal()`, lalu membuat frame dari `FIGMA_PARTS[nama]` dengan `figma.createNodeFromSvg(part.svg)` di posisi `part.x/part.y`.
  3. `new Function` dan `sharedPluginData` sudah dicek dan bekerja di sandbox Figma. `setPluginData` dilarang.
- **Posisi frame yang dipakai:** kolom 1 (x = 0) untuk style tile; kolom 2 (x = 2020) untuk stand, power strip, dan gitar; kolom 3 (x = 4040) untuk mixer. Taruh lembar baru di x = 4040 / 6060 di bawah mixer.

## 6. Aturan yang tetap berlaku

- Merek fiktif dan orisinal, bukan plesetan (D8). Tanpa logo atau teks merek di model.
- Gitar: headstock desain sendiri. Hindari bentuk Flying V, Explorer, SG, dan "open book".
- 1 material per mesh. Glow adalah mesh Neon terpisah, satu warna per mesh (`_Glow`, `_Glow2`, …).
- T5 boleh mengubah bentuk, tetapi posisi port harus tetap dan siluet dengan efek mati tetap terbaca.
- Jangan commit ke `m0-signal-prototype`. Jangan push atau merge tanpa izin pemilik.
