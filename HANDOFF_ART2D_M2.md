# HANDOFF — Konsep 2D untuk M2, gelombang B (Band Room)

Prompt untuk sesi ART2D. Salin semua teks di bawah garis. Rencana M2: `PLAN_M2.md` (disetujui pemilik, D38).

---

Tolong buat konsep 2D aset **Band Room** untuk game Roblox "Rent the Studio". Ini tugas desain saja: jangan menulis kode Luau, jangan membuka Blender, dan jangan mengubah berkas di `src/`, `tests/`, atau `tools/`.

## Sebelum mulai
- Bekerja di cabang `art-2d-concepts`. Gabungkan `main` ke cabang itu dulu, supaya `ART.md` dan `DECISIONS.md` terbaru ikut.
- Baca: `ART.md` (§2.1 tingkat visual, §3 anggaran segitiga, §4 port, §6 siluet), `MAP.md` §7.3–7.4, `DECISIONS.md` D8–D10, D25 poin 5, dan D31.
- Cara kerja sama seperti aset M1: tulis di `art/concept/_tools/gen.mjs`, hasilkan SVG, unggah ke Figma di halaman baru **"M2 — Band Room"**. Jangan mengubah halaman lain.

## Aset

| Aset | Tier | Port (id persis seperti ini) | Catatan bentuk |
|---|---|---|---|
| `SM_DrumKit` | T3–T5 | `kick`, `snare`, `overhead`: XLR (MIC) | bass drum, snare, 2 tom, hi-hat, 1 crash, bangku. Mic kecil sudah menempel di kit, jadi tidak perlu stand terpisah. Bentuk dasar bundar yang bertumpuk harus terbaca dari depan-atas |
| `SM_Bass` | T3–T5 | `out`: TS (INSTRUMENT) | harus beda siluet dari tiga gitar listrik: leher lebih panjang, badan lebih besar, 4 pasak. Headstock orisinal |
| `SM_Keyboard` | T3–T5 | `out`: TRS (LINE), `power` | keyboard panggung di atas stand X. Nanti berdampingan dengan synth dan piano (gelombang C), jadi sisakan ruang untuk pembeda |
| `SM_Mixer_8ch` | T3–T5 | `in1`–`in5`: XLR (MIC), `in6`: TS (INSTRUMENT), `in7` `in8`: TRS (LINE) (diubah, D42), `main_out`: TRS (LINE), `power` | lebih lebar dari `SM_Mixer_4ch`, 8 fader terlihat jelas. Tetap muat di meja rak yang diperlebar |
| `SM_PowerStrip_6` | T3–T5 | `s1`–`s6`: soket daya | keluarga yang sama dengan `SM_PowerStrip_4`, lebih panjang |
| Ruangan Band Room | T3 | — | modul dinding, lantai, pintu, dan panel akustik. Ukuran ruangan 32 × 28 stud, dinding 9. Bahan panel logam dengan aksen krom dan lampu indikator kecil (D25). Tanpa atap (aturan kamera, `MAP.md` §7.3) |

- Untuk tiap alat: lembar orthografik (depan, belakang, kiri, kanan, atas, 3/4), ukuran dalam stud, posisi port, dan lembar tier T3–T5 dengan bagian glow ditandai.
- Lembar siluet: kelima alat berdampingan dengan alat M1 yang mirip (bass dengan tiga gitar, mixer 8ch dengan 4ch, strip 6 dengan strip 4).
- Alat di game diperbesar 1,25–2,4 kali (D31), dan colokannya ditaruh kode di panel kecil di depan alat. Titik port di lembar tetap diperlukan untuk Blender.

## Aturan
- Semua bentuk dan merek orisinal. Tidak ada logo, nama, atau ciri khas produk nyata, juga bukan plesetan (D8).
- Warna hanya dari `T_Palette_512` dan palet glow. Warna glow tidak boleh sama dengan warna port.
- Anggaran segitiga `ART.md` §3. Drum kit boleh sampai 2.500 karena terdiri dari banyak bagian.

## Urutan dan persetujuan
1. Mulai dari `SM_DrumKit` dan `SM_Bass` di T3 dan T5. Minta persetujuan pemilik dulu.
2. Setelah disetujui, kerjakan sisanya, lalu minta persetujuan set lengkap.
3. Perbarui `art/concept/README.md`. Jangan menambah nomor keputusan di `DECISIONS.md`; laporkan hasilnya, nanti sesi utama yang mencatat.
