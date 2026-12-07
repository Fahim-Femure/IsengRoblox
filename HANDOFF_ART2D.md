# HANDOFF — Desain 2D aset (sesi terpisah)

Dokumen ini untuk sesi Claude Code yang mengerjakan **konsep 2D** aset. Sesi utama sedang mengerjakan logika sinyal M0, jadi jangan menyentuh `src/` atau `tests/`.

Baca dulu: `CLAUDE.md`, `ART.md` (wajib, standar aset), `GDD.md` bagian 1, 3.5, 11. Keputusan: `DECISIONS.md` D2, D3, D7, D8.

## 1. Konteks singkat
- Game Roblox "Rent the Studio" (working title): tycoon rental studio band dengan simulasi kabel/sinyal audio.
- Pemilik bekerja sendiri dan mulai dari nol. Balas dalam bahasa Indonesia, jelaskan langkah satu per satu.
- Gaya visual: low-poly bersih, warna hangat, mudah dibaca di layar HP. Satu tekstur palet bersama (ART.md §2).
- Desain 2D ini menjadi acuan sebelum pemodelan di Blender. Blender **tidak** dipakai di sesi ini.

## 2. Tugas
Buat konsep 2D untuk setiap aset di ART.md §7. Untuk tiap aset, hasilkan:

1. **Lembar orthografik:** depan, belakang, samping kiri, samping kanan, atas, dan satu tampilan 3/4.
2. **Ukuran dalam stud** (1 stud = 28 cm), dengan figur manusia setinggi avatar Roblox sebagai pembanding skala.
3. **Posisi port** ditandai di tampilan yang relevan, dengan label `PORT_<portId>` dan jenis konektornya. Port hanya ditandai titik dan label; bentuk port diatur oleh kode (ART.md §4). Daftar port awal ada di §3 di bawah.
4. **Warna** diambil dari satu palet usulan. Buat juga lembar palet (kotak warna + hex) yang nantinya menjadi `T_Palette_512`.
5. **Uji siluet:** semua aset diberi warna hitam polos, ukuran kecil, berdampingan (ART.md §6). Amp dan power strip harus jelas berbeda.

6. **Tingkat visual (ART.md §2.1):** setiap alat punya lembar perbandingan T1–T5 dari tampilan 3/4, dengan bagian glow ditandai. Palet glow dibuat terpisah dari palet badan dan dari warna port.
7. **Gitar (ART.md §2.2):** tiga arketipe (S-style, T-style, LP-style), masing-masing dengan headstock orisinal.
8. **Merek (ART.md §2.3):** usulkan nama dan logo sederhana untuk merek per tier. Pemilik memilih yang final.

Mulai dari **style tile**: mic + amp dalam T1 dan T5, plus palet. Minta persetujuan pemilik dulu, baru kerjakan aset lain.

## 3. Daftar aset dan port awal
Sumber kebenaran port nanti adalah `src/shared/config/devices.luau` (ditulis sesi utama). Jika berbeda dengan daftar di bawah, ikuti file itu.

| Aset | Port |
|---|---|
| `SM_Mic_Dynamic` | `out` XLR (MIC) |
| `SM_MicStand` | — |
| `SM_Guitar_Basic` | `out` TS (INSTRUMENT) |
| `SM_Amp_Basic` | `in` TS (INSTRUMENT), `line_out` TRS (LINE), `power` |
| `SM_Mixer_4ch` | `in1` `in2` XLR (MIC), `in3` `in4` TRS (LINE), `main_out` TRS (LINE), `power` |
| `SM_PowerStrip_4` | `s1`–`s4` power socket |
| `SM_Plug_XLR`, `SM_Plug_TS`, `SM_Plug_TRS`, `SM_Plug_Power` | — (kepala colokan) |
| Ruangan Garage Booth | dinding modular, lantai, pintu, panel akustik |

## 4. Aturan
- **Semua merek fiktif dan orisinal, bukan plesetan** (D8: "Giftson" dan sejenisnya ditolak). Jangan meniru desain ikonik produk nyata secara persis (bentuk headstock, grill, atau logo yang dikenali). Ambil bentuk umum kategorinya saja.
- Tanpa logo, tanpa teks merek nyata.
- Bentuk harus bisa dibangun low-poly sesuai anggaran segitiga di ART.md §3. Hindari detail yang hanya bisa dibuat dengan tekstur.

## 5. Alat dan lokasi file
- Pilih alat bersama pemilik di awal sesi. Opsi yang tersedia: SVG/HTML yang ditulis langsung (presisi, mudah direvisi), Figma lewat MCP, atau gambar generatif untuk mood saja. Untuk lembar orthografik, disarankan SVG.
- Simpan di `art/concept/<aset>/`. Lembar palet di `art/concept/palette/`.
- Bekerja di cabang sendiri, misalnya `art-2d-concepts` dari `main` (main sudah berisi ART.md dan D7). Jangan commit ke `m0-signal-prototype`.
- Catat keputusan desain (palet final, proporsi) di `DECISIONS.md` sebagai D9 dan seterusnya. Periksa nomor terakhir dulu, karena sesi utama juga bisa menambah entri.

## 6. Selesai jika
- Semua aset di §3 punya lembar orthografik + 3/4 + ukuran + port, dan lembar tier T1–T5.
- Tiga arketipe gitar dan usulan merek per tier sudah ada.
- Ada lembar palet dan lembar uji siluet.
- Pemilik sudah menyetujui style tile dan set lengkapnya.
