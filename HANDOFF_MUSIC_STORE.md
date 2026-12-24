# HANDOFF — Desain Music Store (untuk sesi Figma)

**Selesai:** desain disetujui pemilik dan tokonya sudah dibangun (`DECISIONS.md` D37). Berkas ini disimpan sebagai arsip.

Prompt siap tempel untuk sesi desain. Ide pemilik, 24 Des 2026 (`DECISIONS.md` D36). Salin semua teks di bawah garis.

---

Tolong rancang **Music Store** untuk game Roblox "Rent the Studio" di Figma. Ini tugas desain saja: jangan menulis kode Luau, jangan membuka Blender, dan jangan mengubah berkas di `src/`.

## Ide pemilik

Sekarang pemain membeli alat lewat tombol Shop yang membuka daftar tulisan. Itu diganti dengan **satu gedung toko musik bersama** di kota. Pemain bisa berjalan kaki ke sana atau menekan tombol teleport. Di dalam toko ada bagian (section) sendiri untuk tiap jenis barang: gitar di section gitar, mic di section mic, dan seterusnya. Saat membeli, **gambar barangnya harus terlihat**, bukan hanya tulisan.

## Tempat kerja

- File Figma: https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow — buat halaman baru **"Music Store"**. Jangan mengubah halaman lain.
- Baca dulu di `D:\Game_Roblox`: `ART.md` (gaya, palet, penamaan, anggaran segitiga), `MAP.md` §7.3 (aturan kamera), `DECISIONS.md` D9 (palet), D25 (ukuran server), D32 (gaya HUD), D36 (keputusan toko ini).
- Gaya UI mengikuti halaman "HUD game (UI)": panel arang, muka krem, aksen Amber `#F2A33A`, font Titillium Web, Permanent Marker hanya untuk label selotip.

## Ukuran dan batasan bangunan

- Satuan: 1 unit = 1 stud. Avatar tingginya ±5 stud dan berjalan 16 stud per detik. Pakai grid 4 stud.
- **Lahan toko 64 × 64 stud** di ujung jalan utama (tempat plaza di D25), pintu menghadap ke sepanjang jalan supaya terlihat dari plot pemain. Jalan lebarnya 24 stud. Sediakan halaman depan minimal 12 stud dengan **titik teleport 8 × 8** yang menghadap pintu.
- Satu lantai, tanpa tangga. Pintu lebar minimal 10 dan lorong minimal 8, karena sampai 6 pemain bisa berada di dalam bersamaan.
- **Kamera orang ketiga ada di dalam gedung.** Jangan memakai plafon datar rendah. Pilih atap terbuka dengan balok di tepi, atau dinding setinggi 14 stud ke atas dengan atap kaca. Tidak ada balok melintang di atas lorong.
- Gaya low-poly, warna hanya dari palet `T_Palette_512`. Warna konektor port (`ART.md` §4) tidak boleh dipakai untuk dekorasi.
- Dinding dan lantai modular (kelipatan 4 stud) supaya mudah dibuat di Blender.
- Nama toko di papan: **"Music Store"**. Jangan memakai merek, logo, atau nama toko musik nyata, dan jangan memplesetkannya.

## Section dan barang

Setiap section punya warna aksen, papan nama, dan ikon sendiri supaya dikenali dari pintu. Harga di bawah adalah harga pembelian pertama. Harga pembelian berikutnya naik, jadi sediakan ruang untuk angka sampai 6 digit.

| Section | Barang yang dijual sekarang | Harga (Cash) | Syarat Reputation |
|---|---|---|---|
| Guitars | Acoustic Guitar | 100 | – |
| | Electric Guitar | 150 | 8 |
| Microphones | Dynamic Mic | 50 | – |
| Mixers & Amps | 2-Channel Mixer | 80 | – |
| | 4-Channel Mixer | 400 | 8 |
| | Guitar Amp | 120 | 8 |
| Speakers | Small Active Speaker | 90 | – |
| Cables & Power | Power Strip | 40 | – |
| | Premium XLR Cable (beli sekali) | 80 | 3 |
| | Premium Instrument Cable (beli sekali) | 70 | 3 |
| Decor | Band Poster | 30 | – |
| | Round Rug | 60 | 2 |
| | Floor Lamp | 45 | 2 |

- Sediakan tempat untuk barang milestone berikutnya: Bass dan Drums, Keys, mic kondensor, mixer 8 channel, monitor. Tampilkan sebagai rak "Coming soon", bukan ruang kosong.
- Ruangan baru (Practice Room) **tidak** dijual di toko. Pemain membelinya di lahannya sendiri.
- Barang dipajang memakai model yang sudah ada (`SM_Guitar_Acoustic`, `SM_Guitar_SStyle`, `SM_Mic_Dynamic`, `SM_Mixer_2ch`, `SM_Mixer_4ch`, `SM_Amp_Basic`, `SM_Speaker_Small`, `SM_PowerStrip_4`, `SM_Plug_XLR`, `SM_Plug_TS`, `SM_Decor_Poster`, `SM_Decor_Rug`, `SM_Decor_FloorLamp`), dalam versi bersih T2. Kamu hanya merancang perabot pajangannya.

## UI yang perlu dirancang

Semua teks UI dalam bahasa Inggris. Buat dua ukuran: desktop 1366 × 768 dan HP 844 × 390. Tombol sentuh minimal 44 px. Sudut kiri bawah (joystick) dan kanan bawah (tombol lompat) di HP harus kosong.

1. **Tombol teleport** di HUD: "Music Store". Saat pemain berada di toko, tombol yang sama berubah menjadi "Back to studio". Sertakan transisi singkat saat berpindah.
2. **Kartu barang**, muncul saat pemain mendekati pajangan atau mengetuknya. Isi: **gambar barang besar** (di game berupa model 3D yang berputar pelan, bukan foto), nama, satu kalimat kegunaan, harga, jumlah yang dimiliki, dan tombol Buy.
3. **Panel satu section**: kisi kartu bergambar untuk semua barang di section itu, supaya pemain HP tidak perlu mendekati barang satu per satu. Ada tab untuk pindah section.
4. **Keadaan kartu**: bisa dibeli, dibutuhkan klien pertama (tanda "Needed"), Cash kurang (tulis kekurangannya), terkunci Reputation (tulis syaratnya), sudah dimiliki (kabel premium), berhasil dibeli, dan Coming soon.
5. **Label harga kecil** di dunia 3D pada tiap pajangan: nama, harga, dan gembok jika terkunci. Harus terbaca dari 12 stud.

Tanda keadaan tidak boleh hanya dibedakan dengan warna. Tambahkan ikon atau teks.

## Hasil yang diminta di Figma

1. Denah toko dan lahan dari atas, grid 4 stud, dengan ukuran, pintu, jalur jalan, titik teleport, dan letak tiap section.
2. Tampak luar: depan, samping, dan 3/4, siang dan malam.
3. Interior: tampak 3/4 dari pintu, lalu satu gambar untuk tiap section.
4. Lembar perabot: gantungan gitar, dudukan mic, meja mixer, rak speaker, panel kabel, area dekorasi, kasir, papan section. Tulis ukuran tiap perabot dan target segitiganya.
5. UI: semua layar dan keadaan di atas, dua ukuran.
6. Alur: tekan teleport → tiba di depan toko → pilih section → beli → "Back to studio".
7. Tabel ringkas untuk pembuatan: nama mesh (`SM_Store_<Bagian>`), ukuran, pivot tengah bawah, dan posisi (x, z) di lahan.

## Cara menyelesaikan

- Kerjakan denah dan satu tampak luar dulu, lalu **berhenti dan minta persetujuanku** sebelum membuat interior dan UI.
- Simpan sumber SVG di `art/concept/music-store/` pada cabang kerjamu sendiri dan commit di sana. Jangan push dan jangan merge.
- Kalau ada hal yang belum jelas, tanyakan. Jangan menebak ukuran.
- Setelah disetujui, tulis ringkasan akhir berisi tautan frame Figma, tabel ukuran, dan nama cabang, supaya bisa kubawa ke sesi utama.
