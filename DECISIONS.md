# DECISIONS

Format: tanggal — keputusan — alasan. Entri terbaru di bawah.

---

## 2026-12-07 — Profil pemilik (jawaban HANDOFF bagian 3)

| # | Pertanyaan | Jawaban |
|---|---|---|
| 1 | Kemampuan Luau/Studio | Mulai dari nol |
| 2 | Tim | Sendiri. Aset 3D, UI, audio dikerjakan pemilik; eksekusi teknis oleh Claude Code. Tugas ringan boleh lewat Antigravity (Gemini). Audio dicari pemilik. |
| 3 | Target pasar | Umum global (bukan 18+ AS). Avatar R6/R15 bebas; rate DevEx standar. |
| 4 | Nama | Belum final. Kandidat: **"Rent the Studio"**. Cek keunikan nama di Roblox sebelum rilis. |
| 5 | Anggaran/jadwal | Tidak ada target. Estimasi waktu di `ROADMAP.md` (yang mengasumsikan pemilik sudah nyaman dengan Luau) tidak berlaku; ukur dari kecepatan nyata. |
| 6 | OS/editor | Windows 11. Roblox Studio, VS Code, dan Antigravity terpasang. Rojo/Rokit/StyLua/Selene belum terpasang (dicek 2026-12-07). |

Akibat:
- Karena pemilik mulai dari nol, setiap langkah yang harus dikerjakan di Studio dijelaskan langkah demi langkah.
- Audio yang dicari pemilik harus berlisensi jelas atau milik sendiri. Jangan memakai lagu atau band nyata.

---

## 2026-12-07 — Enam ambiguitas spesifikasi (pemilik menyerahkan keputusan ke Claude Code)

### D1. Level sinyal tidak cocok: dua tingkat, bukan satu
- **Error (sambungan ditolak):** pasangan yang di dunia nyata bisa merusak alat atau tidak masuk akal. `SPEAKER_LEVEL` ke input selain speaker; output ke output; input ke input.
- **Warning (sambungan diterima, skor turun):** pasangan yang "dipaksa" tapi tetap bersuara. `levelMatchFactor` diambil dari config `levelMatch[sourceClass][inputClass]`. Nilai awal:

| Sumber ↓ / Input → | MIC input | INSTRUMENT input | LINE input |
|---|---|---|---|
| MIC | 1.0 | 0.5 | 0.4 |
| INSTRUMENT | 0.6 | 1.0 | 0.6 |
| LINE | 0.5 | 0.8 | 1.0 |

- Alasan: GDD 3.3 (ditolak) dan 3.4 (`levelMatchFactor` turun) bertentangan. Dua tingkat memenuhi keduanya. Pemain belajar dari skor yang turun, bukan hanya dari penolakan, sesuai pilar "nyata tapi ramah".

### D2. Jalur gitar di M0: gitar → amp → line out → mixer
- Amp punya port `in` INSTRUMENT (TS) dan port `out` LINE (`TRS_QUARTER`, "Line Out"). Speaker amp bersifat internal dan tidak dimodelkan di M0.
- Mic di depan amp (mic-ing kabinet) ditunda ke fase akustik ruangan.
- Alasan: speaker amp tidak boleh masuk mixer (D1). Line out memberi satu jalur yang jelas dan mudah diajarkan.

### D3. Daya ada di M0, tetapi ringan
- Logika daya (GDD 3.3 aturan 5) diimplementasikan dan dites penuh di `shared/signal`.
- Ruangan M0 punya satu power strip (4 soket, kapasitas dari config). Pemain menyambung daya dengan satu tap per alat.
- Pertanyaan playtest M0: "apakah colok daya terasa seperti pekerjaan?" Jika ya, M1 membuat daya tersambung otomatis.
- Alasan: aturan daya murah untuk dites sekarang. Menyembunyikan atau mengotomatiskannya nanti lebih mudah daripada menambahkannya belakangan.

### D4. Controller Synth Duo = perangkat MIDI, ditunda ke M2
- Controller tidak memakai channel audio. Ia butuh konektor `MIDI` (atau `USB`), yang masuk fase berikutnya.
- Synth Duo baru muncul di M2, jadi M0/M1 tidak terdampak.

### D5. Jumlah channel per alat ditulis eksplisit di config
- `channelsProvided`: drum kit = 3 (kick, snare, overhead), keyboard = 1, alat lain = 1.
- Alasan: kolom "Min. channel" di GDD 4.1 hanya konsisten jika drum dihitung 3. Angka ini sekarang disimpan sebagai data, bukan asumsi tersirat.

### D6. Toolchain
| Alat | Fungsi |
|---|---|
| Rokit | manajer toolchain (`rokit.toml`) |
| Rojo | sinkronisasi file ke Studio |
| StyLua | format |
| Selene | lint |
| Lune | menjalankan tes modul murni di luar Roblox |
| git | versi; satu cabang per milestone |

- Tes M0 memakai runner kecil buatan sendiri yang dijalankan oleh Lune. Jest-Lua/TestEZ butuh runtime Roblox; itu ditunda sampai ada tes yang menyentuh Instance (M1).
- Versi persis diverifikasi saat instalasi, lalu dicatat di `rokit.toml`. Terpasang 2026-12-07: Rokit 1.2.0, Rojo 7.7.1, StyLua 2.6.0, Selene 0.33.0, Lune 0.11.2.
- Risiko yang harus diverifikasi di awal M0: cara `require` yang sama harus jalan di Lune dan di Roblox. Lihat `PLAN.md` langkah 2.

---

## 2026-12-07 — D7. Pipeline aset 3D

Standar lengkap ada di `ART.md`.

- Model final dibuat setelah gerbang M0 lulus. M0 memakai blok berwarna.
  - Alasan: jika sistem sinyal dirombak setelah playtest, model yang sudah jadi bisa terbuang.
- Gaya low-poly dengan **satu tekstur palet bersama** (`T_Palette_512`). SurfaceAppearance/PBR tidak dipakai di MVP.
  - Alasan: Roblox membatasi 1 material per mesh; satu tekstur hemat memori mobile; pemilik bekerja sendiri.
- **Port dan kabel tidak dimodelkan.** Port dimunculkan kode dengan warna + bentuk per konektor. Posisinya diambil dari empty `PORT_<id>` di Blender lalu disalin ke config. Yang dimodelkan hanya kepala colokan.
  - Alasan: aksesibilitas konsisten (GDD 3.5), dan kabel digambar di klien (GDD 12.5).
- Setiap alat wajib lulus uji siluet hitam di ukuran kecil.
  - Alasan: amp, speaker, dan power strip mudah tertukar di layar HP.
- Export FBX, 1 unit Blender = 1 stud, sesuai dokumentasi Roblox (dicek 2026-12-07). Aturan pivot dan collision fidelity belum terverifikasi.

---

## 2026-12-07 — D8. Gaya visual bertingkat, bentuk gitar, dan merek

Usulan pemilik, disetujui setelah diskusi. Rincian di `ART.md` §2.1–2.3.

1. **Makin mahal makin bercahaya.** Lima tingkat visual mengikuti tahap studio (GDD 5.2): T1 Garage (bekas, tanpa efek) sampai T5 Pro (neon penuh, partikel, glow berdenyut).
   - Kabel menyala saat sinyal mengalir, terangnya mengikuti `pathScore`. Dengan begitu efek ikut menunjukkan kualitas sinyal, tidak hanya hiasan.
   - Warna efek diambil dari palet terpisah dan tidak boleh menimpa warna port (kode konektor, aksesibilitas).
   - Bagian yang menyala adalah mesh terpisah bermaterial Neon (aturan 1 material per mesh). Lampu dan partikel dibatasi per ruangan, dan ada opsi kualitas rendah untuk HP.
2. **Bentuk gitar memakai arketipe umum:** S-style (double-cut), T-style (single-cut ramping), LP-style (single-cut tebal).
   - Headstock wajib desain sendiri.
   - Bentuk khas yang pernah dimenangkan Gibson di pengadilan (Flying V, Explorer, SG) dihindari atau diubah jelas.
   - Nama model nyata (Stratocaster, Telecaster, Les Paul, dll.) tidak dipakai di game.
3. **Merek orisinal, bukan plesetan.** Usulan plesetan seperti "Giftson" ditolak.
   - Alasan: plesetan yang jelas menunjuk ke satu merek nyata tetap berisiko klaim merek dagang dan takedown di Roblox. Game ini komersial (Robux), dan manfaat plesetannya kecil. Ini juga konsisten dengan aturan GDD 11 dan HANDOFF.
   - Merek orisinal bertingkat mengikuti studio, dan bisa dipakai untuk kosmetik dan koleksi.
   - Penilaian ini adalah penilaian risiko, bukan nasihat hukum.

---

## 2026-12-07 — D9. Style tile aset disetujui (palet, tier T1/T5, gaya T5 sci-fi)

Disetujui pemilik setelah review di Figma. Sumber: `art/concept/` (generator `_tools/gen.mjs`) dan file Figma di `art/concept/README.md`.

1. **Palet badan `T_Palette_512`:** grid 8×8 sel @ 64 px. 16 warna di baris 0–1 (P00 Charcoal … P15 Chalk), daftar lengkap di `art/concept/palette/`. Sel kosong diisi magenta `#FF00FF` supaya UV yang salah langsung terlihat.
2. **Palet glow** (warna MeshPart Neon, bukan tekstur): G00 Warm LED `#FFE3B0`, G01 Aqua `#4FE3E0`, G02 Violet `#A07CFF`, G03 Rose `#FF6FB5`. Hue-nya sengaja di luar warna konektor (ART.md §4).
3. **Proporsi dasar:** `SM_Mic_Dynamic` 0,85 stud (Ø kepala 0,34) dan `SM_Amp_Basic` 2,0 × 1,6 × 1,0 stud badan (2,17 × 1,82 × 1,18 dengan sudut dan pegangan). Lembar orthografik = geometri dasar.
4. **T1 (Garage):** geometri dasar dengan tanda pakai (warna pudar, lakban, cat terkelupas, bagian hilang atau beda warna). Tanpa efek.
5. **T4–T5: gaya futuristik sci-fi, dan bentuk boleh berubah** (panel bersudut, krom, sirip, halo, bagian melayang, garis neon). Batasnya:
   - posisi port sama dengan geometri dasar (config port satu per alat, bukan per tier);
   - siluet dengan efek mati tetap terbaca sebagai alat yang sama (ART.md §6);
   - mesh glow dipecah per warna: `_Glow`, `_Glow2`, … (ART.md §5).
   - Alasan: pemilik ingin tier atas terasa "heboh", bukan sekadar ditambah glow.
6. **Merek di lembar** (Rustline, Kettle Audio, Solstice Pro) masih contoh. Nama final dipilih pemilik (D8).

---

## 2026-12-07 — D10. Konsep 2D aset lengkap disetujui (alat M0–M1, colokan, ruangan, tier T1–T5, siluet final)

Disetujui pemilik setelah review seluruh lembar di Figma (`art/concept/`, generator `_tools/gen.mjs`). Melengkapi D9 untuk seluruh daftar komponen awal (`ART.md` §7).

1. **Ukuran modul ruangan (`Room_GarageBooth`):** grid 4 stud — dinding 4 × 9 × 0,4 stud, pintu 2 × 6 stud (avatar ±5 stud), lantai 4 × 4 stud, panel akustik 2 × 2 stud, ruang M0 12 × 12 stud (3 × 3 modul lantai). Pivot modul di tengah bawah.
2. **Kepala colokan (`SM_Plug_XLR`, `SM_Plug_TS`, `SM_Plug_TRS`, `SM_Plug_Power`):** pivot di ujung masuk (`y = 0`, `ART.md` §5). Pita penanda warna adalah mesh terpisah `_Band` yang diwarnai kode sesuai konektor (`ART.md` §4; warna konektor tidak diambil dari palet).
3. **Port gitar (`SM_Guitar_SStyle`, `TStyle`, `LPStyle`):** `PORT_out` (`TS_QUARTER` · `INSTRUMENT`) berada di ujung bawah badan pada posisi yang sama untuk ketiga arketipe (satu config port).
4. **Port mixer & power strip:** semua port `SM_Mixer_4ch` (`in1`–`in4`, `main_out`, `power`) berada di pelat datar belakang; keempat soket `SM_PowerStrip_4` (`s1`–`s4`) menghadap ke atas.
5. **Aturan tier per alat (8 alat, T1–T5):**
   - **T1 (Garage):** warna pudar + lakban / bagian hilang, tanpa efek.
   - **T2 (Practice):** geometri dasar bersih, tanpa efek.
   - **T3 (Band Room):** aksen krom + LED indikator kecil (G00).
   - **T4 (Recording):** trim LED badan (G01) + glow lembut.
   - **T5 (Pro):** gaya sci-fi (bentuk boleh berubah, posisi port tetap sama, siluet tetap terbaca saat efek dimatikan — diverifikasi di `silhouette/silhouette_final.svg`).

---

## 2026-12-09 — D11. Daftar aset M1–M3, tier minimum, dan penyesuaian archetype

Disetujui pemilik. Detail di `ART.md` §2.1 dan §7.

1. **Daftar aset per milestone** di `ART.md` §7.2–7.5 menjadi acuan lembar konsep berikutnya (M1, M2, M3, aset 2D/UI). Nama mesh masih usulan sampai lembarnya dibuat.
2. **Archetype M1:** Punk Trio pindah ke M2 karena butuh drum, bass, dan 7 channel. Penggantinya **Garage Duo** (gitar listrik lewat amp + 1 mic vokal, 2 channel), yang cukup dengan alat M0–M1 dan mixer 4ch. Angka toleransi/volume/bayaran di GDD 4.1 adalah nilai awal untuk disetel.
3. **Tier minimum:** alat baru dibuat mulai dari tier tahap studio tempat ia pertama muncul sampai T5 (contoh: mixer 8ch T3–T5, patch panel T5). Alat M0–M1 tetap T1–T5 (D10).
4. **"backing" pada Pop Group** = pemutar backing track (`SM_BackingPlayer`, satu sumber `LINE`).
5. **Output M0–M1:** `main_out` mixer menuju speaker kecil aktif `SM_Speaker_Small`, supaya jalur sinyal terlihat lengkap sampai suara keluar. Input speaker = `TRS_QUARTER` · `LINE` + `POWER`, sama dengan `main_out` mixer 4ch (D10). Koreksi 2026-12-09: versi awal D11 menyebut konektor `SPEAKER`; itu salah, karena `SPEAKER_LEVEL` hanya keluar dari penguat daya, dan mixer M0–M1 tidak punya keluaran itu. Konektor `SPEAKER` tetap dipakai untuk monitor pasif di M2 (ART.md §7.3).

---

## 2026-12-09 — D12. Konsep 2D aset M1 tambahan disetujui

Disetujui pemilik setelah review di Figma. Sumber: `art/concept/` (generator `_tools/gen.mjs`). Melengkapi D10 untuk daftar `ART.md` §7.2.

1. **`SM_Mixer_2ch`** (Garage Booth): kotak miring kecil tanpa fader, 2 channel × 3 kenop + kenop master + meter. Port di pelat belakang: `in1` XLR (MIC), `in2` TS (INSTRUMENT, hi-Z, gitar akustik bisa langsung masuk), `main_out` TRS (LINE), `power`.
2. **`SM_Speaker_Small`**: speaker aktif trapesium tegak tanpa pegangan atas (siluet beda dari amp). Port belakang: `in` TRS (LINE), `power` (koreksi D11).
3. **`SM_Guitar_Acoustic`**: badan bulat tebal 0,34 stud, lubang suara + rosette, headstock mahkota bertakik orisinal. `PORT_out` di ujung bawah seperti gitar listrik.
4. **`SM_Rack_Slot`**: meja rak 3,0 × 1,6 stud, tinggi 2,42 stud. Atas = slot mixer, rak bawah = slot power strip, rel kabel di belakang. Titik slot = empty `SLOT_<id>` di Blender (seperti `PORT_`), disorot kode.
5. **Ruangan Practice Room (T2):** modul grid 4 stud yang sama dengan Garage Booth. Dinding krem + wainscot teal, lantai papan kayu, pintu gelap berkaca; ruang 16 × 12 stud.
6. **Dekorasi dasar:** poster abstrak (tanpa teks/logo), karpet 4 × 3 stud, lampu lantai 3,45 stud (cahaya = `PointLight` oleh kode). Tier dekorasi belum ditetapkan.
7. **Tier T1–T5** untuk mixer 2ch, speaker kecil, gitar akustik, dan meja rak mengikuti aturan D9/D10.
8. **Belum dibuat:** penanda klien (titik antre, area duduk), menunggu rancangan UI antrean M1.

---

5. **Output M0–M1:** `main_out` mixer menuju speaker kecil `SM_Speaker_Small` (konektor `SPEAKER`), supaya jalur sinyal terlihat lengkap sampai suara keluar.

---

## 2026-12-09 — D13. Band legendaris, alat koleksi, dan trading

Nomor D9–D12 sudah dipakai sesi desain 2D di cabang `art-2d-concepts`. Rincian desain: GDD bagian 16.

Usulan pemilik, disesuaikan setelah diskusi:
1. **Band legendaris = band fiktif orisinal**, bukan band nyata.
   - Alasan: Roblox menghapus konten setelah laporan IP dan melarang peniruan identitas (Community Standards). Aturan proyek juga melarang nama band nyata.
2. **Alat legendaris dibeli dengan Cash.** Jika Cash kurang, UI menawarkan paket Cash (developer product). Tidak ada pembelian alat langsung dengan Robux.
   - Peluang kemunculan band tidak bisa dipengaruhi Robux, termasuk lewat Skip antrean.
   - Alasan: pembelian yang menaikkan peluang item acak termasuk kebijakan paid random items Roblox (wajib publikasi peluang, dan ada pengguna yang harus diblokir). Paket Cash menghasilkan jumlah pasti, jadi tidak termasuk.
3. **Trading dan jual beli antar pemain hanya memakai Cash**, dijadwalkan di M5, dengan pengecekan `PolicyService` `IsPaidItemTradingAllowed`.
   - Cash bisa dibeli dengan Robux, jadi alat legendaris diperlakukan sebagai item berbayar.
   - Alasan memilih M5: trading adalah sumber utama eksploit duplikasi item, jadi baru dibuka setelah save dan transfer atomik teruji. Ini merevisi GDD 14 (sebelumnya trading di luar cakupan).
4. **Alat legendaris hanya kosmetik dan prestise.** Pasokan terbatas dengan nomor seri, bisa dipajang di luar studio, dan masuk leaderboard "Koleksi dengan valuasi tertinggi".
   - Valuasi diambil dari nilai katalog × kelangkaan, bukan dari harga trade.
   - Alasan: menjaga pilar 5 (bukan pay-to-win), dan valuasi dari harga trade bisa dimanipulasi lewat trade palsu antar akun.

Sumber kebijakan (dicek 2026-12-09): about.roblox.com/community-standards ("Paid Item Trading", "Fraud", "Intellectual Property Violations"), create.roblox.com/docs/production/monetization/paid-random-items, dan referensi PolicyService. Roblox Terms of Use tidak bisa dibuka (HTTP 403), jadi belum diverifikasi. Cek ulang sebelum M3/M5.

---

## 2026-12-09 — D14. Band legendaris: tile Rock, tier Legendary, dan pajangan disetujui

Disetujui pemilik setelah review di Figma (halaman "Band legendaris (M3)"). Sumber: `art/concept/legendary/`, generator `_tools/gen.mjs`. Melengkapi D13 dan GDD 16.

1. **Band Rock: Copper Howl** (hard rock, nuansa akhir 70-an).
   - Anggota: Rook (vokal), Vela (gitar), Dune (bass), Brann (drum).
   - Nama band dicek di internet, hasilnya bersih (`legendary/NAME_CHECK.md`). Ulangi pengecekan, termasuk merek dagang, sebelum rilis M3.
2. **Tier Legendary** (di atas T5) berlaku untuk semua band:
   - bentuk alat khas band yang tetap terbedakan dari alat T5 biasa saat efek dimatikan (lembar uji siluet per band);
   - satu efek tanda tangan per band: 1–2 mesh glow (`_Glow`, `_Glow2`, satu warna palet glow per mesh), ditambah denyut dan partikel oleh kode;
   - tanpa warna port (ART.md §4);
   - posisi port sama dengan alat dasarnya;
   - hanya kosmetik (GDD 16.2).
3. **Pajangan luar studio `SM_Display_Pedestal`**, satu desain untuk semua band:
   - alas oktagon Ø 2,8 stud, vitrin setinggi 4,76 stud;
   - cincin aksen `_Accent` berwarna utama band;
   - lampu sorot `_Glow` G00;
   - pelat nomor seri (misalnya `#012 / 500`); teks dan logo pelat digambar kode lewat SurfaceGui.
4. **Gitar legendaris Copper Howl** (`SM_Guitar_Legend_CopperHowl`):
   - LP-style dengan taring di sisi bass, tanduk tajam di sisi treble, dan headstock "telinga";
   - merek fiktif Aurora Strings;
   - efek "Lolong": trim tepi G00 + 3 busur G03.

---

## 2026-12-09 — D15. Set lengkap band legendaris disetujui (Jazz, Elektronik, Pop)

Disetujui pemilik setelah review di Figma (halaman "Band legendaris (M3)"). Sumber: `art/concept/legendary/`. Melengkapi D14; aturan tier Legendary dan pajangan dari D14 berlaku untuk ketiga band.

1. **Lantern Quarter** (Kota Jazz; cool jazz, nuansa 50–60-an).
   - Anggota: Marlo (vokal), Ives (piano), Saul (bass), Tova (drum).
   - Alat legendaris: `SM_Mic_Legend_LanternQuarter`, mic lentera vintage (Solstice Pro). `PORT_out` XLR di dasar, sama dengan `SM_Mic_Dynamic`. Di pajangan, mic dipasang di tiang 1,2 stud.
   - Efek "Asap lentera": `_Glow` G00 (inti cahaya), `_Glow2` G02 (cincin asap).
   - Aksen pajangan: P14.
2. **Neon Abacus** (Kota Elektronik; synth-pop, nuansa awal 80-an).
   - Anggota: Kip (synth), Lume (synth & vokal), Pell (drum machine).
   - Alat legendaris: `SM_Synth_Legend_NeonAbacus`, synth abakus (Ohmwerk).
   - Port `out` (TRS LINE) dan `power` di belakang masih usulan, sampai config synth dibuat di M2.
   - Efek "Sinus": `_Glow` G01 (gelombang), `_Glow2` G03 (manik).
   - Aksen pajangan: P11.
3. **Starling Avenue** (Kota Pop; dance-pop, nuansa 2000-an).
   - Anggota: Juno (vokal utama), Remy (vokal), Tali (vokal & keys), Nico (gitar).
   - Alat legendaris: `SM_Guitar_Legend_StarlingAvenue`, S-style dengan tanduk bersayap dan headstock "bulu" (Bluefret). `PORT_out` sama dengan gitar biasa.
   - Efek "Kilau": `_Glow` G03 (garis sapuan), `_Glow2` G02 (bintang).
   - Aksen pajangan: P09.
4. **Nama dicek di internet** (`legendary/NAME_CHECK.md`).
   - Nama "Polyglass" dibuang karena dipakai sebagai merek komersial.
   - Ulangi pengecekan, termasuk merek dagang, sebelum rilis M3.
5. **Generator:** band baru cukup ditambah sebagai objek data (`BANDS` di `_tools/gen.mjs`). Lembar identitas, anggota, orthografik, Legendary, dan siluet dibuat otomatis.

---

## 2026-12-09 — D16. Grade band istimewa: Rare, Epic, Legendary, Mythical

Nomor D14–D15 sudah dipakai sesi desain 2D di cabang `art-2d-concepts` (band legendaris disetujui). Rincian: GDD 16.0, ART.md §2.4.

1. **Empat grade, 40 band fiktif orisinal:** Rare 25, Epic 10, Legendary 4 (D14–D15), Mythical 1. Setiap band punya satu alat khas dengan grade yang sama. (Usulan pemilik.)
2. **Biaya produksi turun di grade rendah:**
   - Rare: arketipe dasar + finishing, tanpa glow, kit kostum bersama.
   - Epic: satu detail unik + satu glow.
   - Alasan: 40 band terlalu berat untuk satu orang bila semuanya dibuat penuh. Generator data-driven sesi 2D (D15) dan kit kostum bersama membuat Rare murah.
3. **Kemunculan bergantung progres:** Rare dari studio tahap 2, Epic dari tahap 3 (lebih sering untuk spesialisasi yang cocok), Legendary per kota, Mythical setelah prestige pertama. Peluang tidak bisa dipengaruhi Robux (D13), dan ditampilkan di panel info demi transparansi.
4. **Pasokan awal per alat:** Rare 5.000, Epic 1.500, Legendary 500, Mythical 50. Nomor seri global dengan penghitung atomik lintas server; pendekatannya diverifikasi di M3. Semua angka ada di config dan disetel dari playtest.
5. **Rilis bertahap:** M3 membuka Mythical 1 + Legendary 4 + Epic 4 + Rare 8. Sisanya dirilis di M5 sebagai konten live-ops.
   - Alasan: beban aset M3 tetap realistis, dan rilis berkala memberi alasan pemain kembali.
6. Grade ditampilkan dengan warna + teks nama grade (aksesibilitas). Warnanya berbeda dari warna port.

---

## 2026-12-09 — D17. Warna grade dan kit kostum Rare disetujui (D16 Gate 1–2)

Disetujui pemilik setelah review di Figma (halaman "Band istimewa — grade (M3/M5)"). Sumber: `art/concept/special/grade-system/`, generator `_tools/gen.mjs` (`GRADES`, `KIT_*`). Melengkapi D16, GDD 16.0, dan ART.md §2.4.

1. **Warna grade** untuk label UI dan aksen pajangan:

   | Grade | Hex | Teks label | Kontras |
   |---|---|---|---|
   | Rare | `#3A9AD9` (biru langit) | `#1E1D22` | 5,4:1 |
   | Epic | `#B8D84A` (limau) | `#1E1D22` | 10,3:1 |
   | Legendary | `#E07A1F` (jingga) | `#1E1D22` | 5,6:1 |
   | Mythical | `#A3195B` (anggur) | `#FAF6EF` | 6,8:1 |

   - Jarak warna CIE76 ΔE ≥ 30 terhadap semua warna port (ART.md §4), cincin port `#FAF6EF`, dan glow G00–G03. Jarak antar-grade ≥ 67. Ungu ditolak karena ΔE 26 terhadap G02.
   - Label = pil warna + nama grade (teks), kontras ≥ 4,5:1.
   - Warna grade dipakai di UI, panel band, pelat seri, dan aksen pajangan. Tidak dipakai di badan alat atau di dekat port.
2. **Pajangan:** Rare, Epic, dan Legendary memakai `SM_Display_Pedestal` (D14). Cincin `_Accent` tetap berwarna band. Grade ditandai strip tipis `_Grade` di atas pelat seri, diwarnai kode. Mythical memakai pajangan khusus.
3. **Kit kostum bersama untuk anggota Rare** (R15):
   - 4 pakaian dasar: `kaus`, `kemeja`, `cutbray`, `gaun`;
   - 18 bagian tukar: rambut ×6, topi ×4, luaran ×4, aksesori ×4;
   - 3 slot warna dari palet band: a = utama, b = kedua, c = aksen; warna rambut terpisah;
   - anggaran: figur + 3–4 bagian ≤ 1.500 segitiga.

---

## 2026-12-09 — D18. Band Mythical: Tidebell disetujui (D16 Gate 3)

Pemilik memilih opsi B dari 3 opsi konsep, dengan permintaan "efek dibuat lebih mewah", lalu menyetujui set lengkapnya. Sumber: `art/concept/special/mythic/`.

1. **Tidebell** (ambient / world-fusion, tanpa era).
   - Anggota: Maren (vokal & lira), Sefa (lonceng tangan), Ondo (dengung bass).
   - Opsi yang tidak dipilih: Ninth Meridian, Cinder Foundry. Namanya bersih dan boleh dipakai ulang di roster.
2. **Alat `SM_Lyre_Mythic_Tidebell`:** lira lonceng (lengan kayu berfiligri perak, mahkota gelombang, 6 senar, 4 lonceng), merek fiktif Solstice Pro. `PORT_out` TS (INSTRUMENT) di belakang pangkal. Target 1.500–2.500 segitiga.
3. **Efek beranimasi berlapis** (satu warna per mesh; warna boleh dipakai ulang di mesh lain):

   | Mesh | Warna | Bagian |
   |---|---|---|
   | `_Glow` | G00 | lonceng |
   | `_Glow2` | G02 | trim lengan |
   | `_Glow3` | G01 | senar |
   | `_Glow4` | G03 | mahkota |
   | `_Glow5` | G01 | riak |
   | `_Glow6` | G00 | tetes orbit |

   - Siklus 6 frame ±6 dtk: diam, petik, lonceng berurutan, gelombang mahkota, puncak pasang (dengan partikel), mode hemat.
   - Jumlah partikel dan lampu dari config. Mode kualitas rendah = Neon statis.
4. **Pajangan khusus `SM_Display_Mythic_Tidebell` ("Kolam Pasang")**:
   - kolam batu berair + lengkung batu 5,6 stud;
   - `_Glow` G00 (inlay lengkung), `_Glow2` G01 (riak kolam);
   - pelat seri dengan strip grade anggur `#A3195B`.

---

## 2026-12-09 — D19. Roster 35 band Rare + Epic dan gelombang M3 disetujui (D16 Gate 4)

Disetujui pemilik. Sumber data: `ROSTER` dan `M3_PICK` di `art/concept/_tools/gen.mjs`. Tabel: `art/concept/special/roster/ROSTER.md`. Cek nama: `legendary/NAME_CHECK.md`.

1. **Roster:** Epic 10 + Rare 25, tersebar di 4 tema kota (GDD 6) ditambah akustik dan podcast. Semua nama sudah dicek di internet. Tujuh kandidat dibuang karena terlalu dekat dengan band nyata. Ulangi pengecekan, termasuk merek dagang, sebelum rilis.
2. **Gelombang M3:**
   - Epic 4: Ember Turbine, Moonlit Tram, Sugar Satellite, Juniper Ferry.
   - Rare 8: Voltmarrow, Tin Basilisk, Saltwire, Saffron Quay, Cobalt Tea Room, Basement Aurora, Gumdrop Signal, Willow Bench.
   - Alasan: semua alatnya memakai arketipe dasar yang sudah ada (gitar, akustik, mic dinamis, amp, mixer 4ch). Akibatnya, tidak ada Epic Elektronik di M3.
3. **Sisanya** (Epic 6, Rare 17) masuk M5 dan untuk sekarang hanya ada di roster. Band dengan alat bass, keyboard, synth, drum, controller, atau mic kondenser/broadcast menunggu arketipe dasarnya di M2 (ART.md §7.3).

---

## 2026-12-09 — D20. Lembar gelombang M3 band istimewa disetujui (D16 Tahap E)

Disetujui pemilik setelah review di Figma (halaman "Band istimewa — gelombang M3 (Epic 4 + Rare 8)"). Sumber: `art/concept/special/epic/` dan `special/rare/`. Data band ada di `SPECIALS` pada `_tools/gen.mjs`.

1. **Epic 4:**

   | Band | Mesh alat | Detail unik | Glow |
   |---|---|---|---|
   | Ember Turbine | `SM_Guitar_Epic_EmberTurbine` | 3 sirip pembuang panas | G00 |
   | Moonlit Tram | `SM_Guitar_Epic_MoonlitTram` | pantograf di atas headstock | G01 |
   | Sugar Satellite | `SM_Mic_Epic_SugarSatellite` | cincin satelit miring + antena | G03 |
   | Juniper Ferry | `SM_Guitar_Epic_JuniperFerry` | pickguard daun menjulur | G00 |

   - Anggota memakai kit kostum (D17) ditambah satu bagian khusus per anggota.
2. **Rare 8:** Voltmarrow, Tin Basilisk, Saltwire, Saffron Quay, Cobalt Tea Room, Basement Aurora, Gumdrop Signal, Willow Bench.
   - Mesh alat `SM_<Kategori>_Rare_<BandId>`: arketipe dasar + warna band + 1 aksen, tanpa glow.
   - Anggota sepenuhnya dari kit kostum bersama.
3. **Siluet:** alat Epic dengan efek mati terbedakan dari alat T5 biasa. Alat Rare boleh bersiluet sama dengan arketipe dasarnya.
4. **Pajangan:** `SM_Display_Pedestal` (D14) dengan `_Accent` berwarna utama band dan strip `_Grade` (D17). Alat lebar (amp) dipajang diputar 45°; ukuran vitrin untuk alat lebar dicek ulang saat pemodelan.
5. **Port** sama dengan arketipe dasarnya, jadi tidak perlu config port baru.

---

## 2026-12-09 — D21. Model server dan urutan desain peta

Rincian: `MAP.md`.

1. **Beberapa plot pribadi per server**, berdampingan di jalan bersama. Nilai awal 6 plot = 6 pemain per server (config).
   - Plot dan isinya tetap milik satu pemain; hanya server yang mengubahnya. Pemain lain hanya bisa melihat area publik (fasad, pajangan).
   - Alasan: pajangan alat istimewa (D13) dan trading (GDD 16.3) butuh pemain lain di server yang sama. Ini merevisi GDD 5.1, yang sebelumnya menyebut "instance lokal".
   - Solo tetap utama: tidak ada progres yang butuh tetangga.
2. **Urutan desain peta:** denah 2D di Figma (ART2D) → greybox di Roblox Studio (M1) → kit modular di Blender.
   - Alasan: rasa peta (jarak, kamera HP, keterlihatan pajangan) hanya bisa diuji di engine. Revisi denah 2D jauh lebih murah daripada revisi model 3D.
3. Area bersama untuk panggung kedatangan band istimewa (M3) dan pos trading (M5) disediakan lahannya sejak denah pertama.

---

## 2026-12-09 — D22. Ukuran zona peta untuk config greybox (MAP.md, G1–G2)

Disetujui pemilik setelah review denah plot (G1) dan denah server + alur (G2) di Figma (halaman "Peta (denah 2D)"). Sumber: `art/concept/map/`, data `PZ`, `PDOORS`, `SRV`, `SHARED` di `_tools/gen.mjs`. Semua angka dalam stud, nilai awal untuk config greybox (M1).

1. **Plot: 112 × 116** (MAP.md menyebut ±120 × 100).
   - Diubah karena S5 ditempatkan di ujung koridor supaya jalan dari spawn ke S5 tetap ±126 stud ≈ 7,9 dtk pada WalkSpeed 16. WalkSpeed bawaan dicek di greybox.
   - Koordinat: x = lebar plot, z = kedalaman dari tepi jalan.

   | Zona | Ukuran (x × z) | Posisi (x, z) |
   |---|---|---|
   | Area pajangan (6 pedestal) | 44 × 16 | 4, 3 |
   | Slot Mythical (Kolam Pasang) | 16 × 16 | 64, 3 |
   | Jalan masuk | 8 × 24 | 52, 0 |
   | Spawn pemilik | 8 × 8 | 88, 6 |
   | Papan nama + harga studio | 20 × 3 | 84, 18 |
   | Fasad | 104 × 2 | 4, 22 |
   | Lobi / resepsionis | 24 × 16 | 44, 24 |
   | Toko alat | 12 × 12 | 32, 24 |
   | Koridor utama | 8 × 46 | 52, 40 |
   | S1 Garage Booth | 16 × 16 | 36, 42 |
   | S2 Practice Room | 20 × 16 | 60, 42 |
   | S3 Band Room | 24 × 20 | 28, 60 |
   | S4 Recording Studio | 28 × 24 | 60, 60 |
   | S5 Pro Studio | 32 × 28 | 40, 86 |

2. **Pintu dan koridor: lebar 8** (avatar ±4 + klien NPC ±4 berpapasan).
   - Modul pintu ruangan D10 (lebar 2) diganti lebarnya menjadi 8 saat kit modular dibuat. Lebar karakter R15 dicek di greybox.
3. **Studio yang belum dibeli:** lahan kosong berpagar + papan harga.
   - Harga S3 6.000 Cash (GDD 7.3). Harga S4 dan S5 dari config.
4. **Kamera default:** dari depan-kanan atas ke belakang-kiri.
   - Dinding yang menghadap kamera memudar, dan atap studio dilepas.
   - Apakah S5 muat di layar HP dicek di greybox.
5. **Server: 512 × 256**, berisi 6 plot (3 utara, 3 selatan, menghadap jalan) dengan jarak antarplot 8.
   - Jalan utama 24 (trotoar 4 + jalan 16 + trotoar 4).

   | Area bersama | Ukuran | Milestone |
   |---|---|---|
   | Plaza spawn server | 60 × 104 | M1 |
   | Papan leaderboard | 44 × 6 | M5 |
   | Halte klien barat/timur | 16 × 6 | M1 |
   | Panggung kedatangan band | 56 × 40 | M3 |
   | Parkir van band | 56 × 14 | M3 |
   | Pos trading | 64 × 48 | M5 |

6. **Alur:**
   - Pemain langsung spawn di plotnya; plaza hanya saat masuk server.
   - Plaza dan pos trading berjarak ±20 dtk dari plot ujung, jadi perlu tombol teleport UI (dicek di greybox).
   - Band istimewa: van → panggung (efek grade + pengumuman) → van ke plot tujuan → lobi → studio.
   - Klien NPC: halte → trotoar → lobi (antre) → studio → pulang.

---

## 2026-12-09 — D23. Plot menjadi gedung studio 5 lantai

> Dibatalkan oleh D24.

Usulan pemilik. Rincian: `MAP.md` §7.

1. **Setiap plot adalah gedung 5 lantai, satu lantai per studio** (L1 Garage Booth sampai L5 Pro Studio). Lantai yang belum dibeli tampil sebagai rangka perancah dengan spanduk harga.
   - Ini menggantikan tata letak satu lantai di D22 §1–4.
   - Model server, jalan, dan area bersama (D22 §5) tetap. Denah server diperbarui menyesuaikan tapak plot baru.
2. **Arah visual:**
   - fasad berlapis tier dari bawah ke atas (bata garasi sampai kaca neon);
   - lift kaca di luar gedung;
   - papan nama menyala di atap;
   - etalase pajangan di lantai dasar;
   - jendela studio aktif berpendar sesuai skor sinyal.
3. **Navigasi:** lift + tangga + tombol lantai di UI untuk plot sendiri. Kamera memotong lantai di atas lantai aktif, supaya satu studio penuh terlihat di HP.
4. Alasan:
   - pertumbuhan gedung membuat progres terlihat dari jalan dan memberi siluet ikonik untuk thumbnail;
   - tapak plot mengecil sehingga server lebih padat.
   - Risikonya ada di navigasi vertikal dan kamera HP, jadi keduanya wajib diuji saat greybox (M1).

---

## 2026-12-09 — D24. Batalkan gedung 5 lantai (D23): plot satu lantai yang melebar per tahap

Keputusan pemilik setelah melihat konsep gedung 5 lantai (P1). Rincian: `MAP.md` §7.

1. **D23 dibatalkan.** Plot tidak memakai lantai bertingkat.
   - Alasan pemilik: gedung terasa sempit untuk game tycoon, yang biasanya punya plot besar. Gedung tertutup 5 lantai juga membuat kamera orang ketiga sulit dipakai.
2. **Plot tetap satu lantai dan melebar ke samping setiap kali studio baru dibeli.** Satu tahap studio membuka satu lahan baru.
   - Lahan dicadangkan penuh di server sejak awal, jadi plot tetangga tidak tumpang tindih.
   - Lahan berikutnya tampil berpagar dengan papan DIJUAL, harga, dan hologram studio.
3. **Kenyamanan kamera menjadi syarat desain:** orang ketiga, orang pertama, zoom jauh, dan layar HP. Aturan POV ada di `MAP.md` §7.3. Pokoknya:
   - tanpa atap dan plafon;
   - semua studio menghadap promenade lebar 24 dengan dinding rendah + kaca;
   - tidak ada benda di atas jalur jalan.
4. Ukuran zona di `MAP.md` §7.4 masih usulan. Ukuran final dicatat sebagai keputusan baru setelah gerbang R2 (denah server baru).
5. Lembar gedung 5 lantai (`art/concept/map/building/`) disimpan sebagai arsip dan tidak dilanjutkan.

---

## 2026-12-09 — D25. Ukuran plot melebar dan server baru untuk config greybox (MAP.md §7, R1–R2)

Disetujui pemilik setelah review R1 (denah plot, tahap pertumbuhan, kamera & POV) dan R2 (denah server, tampak malam, fasad studio) di Figma, halaman "Plot melebar (D24)". Sumber: `art/concept/map/expand/`, data `XP`, `XPAR`, `XST`, `XZ`, `XSRV`, `XSHARED` di `_tools/gen.mjs`. Semua angka dalam stud, nilai awal untuk config greybox (M1). Ini menggantikan tabel plot di D22 §1; tabel area bersama D22 §5 tetap berlaku.

1. **Plot: 260 × 88, dicadangkan penuh di server sejak awal.** Koordinat: x = lebar plot (0 = kiri dilihat dari jalan), z = kedalaman dari tepi jalan.

   | Lahan | Dibuka di | Posisi x | Lebar |
   |---|---|---|---|
   | Lahan awal | tahap 1 (S1) | 96 | 80 |
   | Lahan 2 (kanan) | tahap 2 (S2) | 176 | 36 |
   | Lahan 3 (kiri) | tahap 3 (S3) | 56 | 40 |
   | Lahan 4 (kanan) | tahap 4 (S4) | 212 | 48 |
   | Lahan 5 (kiri) | tahap 5 (S5) | 0 | 56 |

   Lebar lahan dimiliki per tahap: 80 → 116 → 156 → 204 → 260.

2. **Zona:**

   | Zona | Ukuran (x × z) | Posisi (x, z) |
   |---|---|---|
   | S1 Garage Booth | 24 × 24 | 100, 44 |
   | S2 Practice Room | 28 × 24 | 180, 44 |
   | S3 Band Room | 32 × 28 | 60, 44 |
   | S4 Recording Studio (ruang rekam + ruang kontrol) | 40 × 32 | 216, 44 |
   | S5 Pro Studio (ruang rekam + ruang kontrol) | 48 × 36 | 4, 44 |
   | Lobi / resepsionis | 28 × 20 | 132, 44 |
   | Toko alat | 12 × 12 | 160, 44 |
   | Halaman depan (publik) | 260 × 20 | 0, 0 |
   | Promenade | 260 × 24 | 0, 20 |
   | Slot Mythical (pulau Kolam Pasang) | 12 × 12 | 130, 4 |
   | Jalan masuk (2) | 8 × 20 | 122, 0 dan 142, 0 |
   | Spawn pemilik | 8 × 8 | 128, 28 |
   | Pilon gerbang (2, tinggi 16, tanpa palang atas) | 3 × 3 | 118, 16 dan 151, 16 |

   - Pedestal pajangan: 6 buah di z 10, x 102 / 109,2 / 116,4 / 155,6 / 162,8 / 170.
   - Pintu studio lebar 8, di tengah dinding depan. Dinding studio 9 (modul D10); sisi promenade dinding rendah 3 + kaca sampai 9. Tanpa atap/plafon (aturan POV, `MAP.md` §7.3).
   - Lampu taman tinggi 7 di setiap tepi depan lahan.
   - Jalan kaki spawn → studio terjauh (S4/S5): ±124 stud ≈ 7,8 dtk pada WalkSpeed 16. WalkSpeed bawaan dicek di greybox.

3. **Server: 984 × 200**, 6 plot (3 utara menghadap selatan, depan di z 88; 3 selatan menghadap utara, depan di z 112).
   - Plot pertama mulai di x 72, celah antarplot 16 (plot di x 72, 348, 624).
   - Jalan utama 24 (z 88–112: trotoar 4 + jalan 16 + trotoar 4).
   - Area bersama (ukuran tetap dari D22 §5), posisi baru:

   | Area | Ukuran | Posisi (x, z) |
   |---|---|---|
   | Plaza spawn server | 64 × 120 | 0, 40 |
   | Papan leaderboard | 44 × 6 | 10, 44 |
   | Halte klien barat | 16 × 6 | 46, 114 |
   | Panggung kedatangan band | 56 × 40 | 916, 24 |
   | Parkir van band | 56 × 14 | 916, 70 |
   | Pos trading | 64 × 48 | 904, 128 |
   | Halte klien timur | 16 × 6 | 952, 114 |

4. **Tombol teleport UI ke plaza dan pos trading wajib** (D22 §6 menyebutnya perlu dicek). Alasannya, jalan kaki dari plot ujung ke plaza ±45 dtk.
5. **Visual studio per tier** (lembar fasad R2): S1 bata, S2 plester + lis teal, S3 panel logam + krom, S4 panel akustik + LED G01, S5 arang + neon G02. Sesi aktif menyalakan lampu G00 di atas dinding rendah. Tidak memakai warna port; P09/P10 dihindari.
6. Nilai kamera bawaan Roblox (FOV, jarak zoom) dan perilaku kamera terhadap kaca dicek di greybox sebelum kit modular dibuat.

---

## 2026-12-09 — D26. Ganti nama 18 band istimewa dan 6 anggota setelah cek nama ulang

Disetujui pemilik. Rincian dan alasan per nama: `art/concept/legendary/NAME_CHECK.md` (bagian "Ganti nama setelah cek ulang pemilik"). Data: `ROSTER` dan `SPECIALS` di `art/concept/_tools/gen.mjs`, `art/concept/special/roster/ROSTER.md`. Merevisi nama di D19–D20.

1. **Cek ulang pemilik** (Gemini lewat Antigravity) atas 35 band Rare/Epic dan 36 nama anggota gelombang M3. USPTO, EUIPO, dan WIPO tidak bisa ditanyakan langsung; cek merek dagang memakai pencarian web dan Justia.
2. **Band diganti** (pengganti pertama pemilik). Id band dan nama mesh mengikuti slug nama baru.
   - Ditolak (nama dipakai label/band/perusahaan nyata): Ninth Meridian → Aphelion Desk; Pixel Harbor → Bitrate Beacon; Voltmarrow → Brittle Coil; Saltwire → Brine Fins; Paper Engines → Folded Margin; Glass Arcade → Cabinet Scanline.
   - Peringatan (dekat dengan grup, venue, podcast, atau game nyata): Cinder Foundry → Clinker Loom; Neon Lullaby → Penthouse Curfew; Midnight Ledger → Punchcard Organ; Plum Street Quintet → Damson Alley Five; Velour Avenue → Chenille Lobby; Chrome Peach → Persimmon Strobe; Basement Aurora → Vault Daybreak; Kilowatt Garden → Dynamo Trellis; Velvet Postcard → Airmail Sequins; Marigold Arcade → Marigold Concourse; Two Mugs Morning → Kettle & Toast; Night Owl Bureau → Deadbolt Broadcast.
   - Sugar Satellite tetap; hanya anggotanya yang diganti.
3. **Anggota diganti:** Sugar Satellite: Dixie → Pippa, Lolly → Mimi; Tin Basilisk: Rook → Bram; Vault Daybreak: Juno → Zev; Brine Fins: Dell → Cal; Saffron Quay: Pratt → Otis.
4. **Cek ulang di sesi ART2D** (pencarian web `"<nama>" band`, 2026-12-09): ke-17 nama band baru bersih. Nama anggota baru tidak bentrok dengan anggota lain.
5. Catatan: "Kettle & Toast" berbagi kata "Kettle" dengan merek alat fiktif Kettle Audio. Keduanya fiktif; diterima pemilik.
6. Sebelum rilis M3, cek nama diulang dengan pencarian merek dagang resmi.


---

## 2026-12-09 — D27. Keputusan dasar Milestone 1 (K1–K7)

Disetujui pemilik ("Setuju semua"). Rincian dan alasan: `PLAN_M1.md` §1. Coding M1 baru dimulai setelah gerbang M0 lulus.

1. **K1 — Kabel dibeli per jenis**, lalu jumlahnya tidak terbatas.
2. **K2 — Kabel daya** otomatis atau manual mengikuti hasil playtest M0 (Q5, D3). Default bila Q5 ≥ 4: daya tersambung otomatis saat alat dipasang.
3. **K3 — Alat dipasang di slot rak yang tetap** per studio (tap slot → pilih dari inventaris).
4. **K4 — Save memakai ProfileStore** (`lm-loleris/profilestore` 1.0.3), di-vendor dan dibungkus `SaveService`. Lisensinya dicek sebelum di-vendor.
5. **K5 — Telemetri memakai `AnalyticsService`** (`LogOnboardingFunnelStepEvent`, `LogEconomyEvent`, `LogCustomEvent`), ditambah log `[Playtest]`.
6. **K6 — Peta M1 = greybox plot D25 tahap 1–2**, 6 plot per server. Tahap 3–5 berupa lahan cadangan berpagar.
7. **K7 — Satu sesi 45 detik** (config), dimulai dengan tombol "Start session". Klien boleh ditolak tanpa penalti di M1.

---

## 2026-12-09 — D28. 40 NPC klien biasa: desain dipakai, nama universal, wajah sederhana, kulit netral

Draf dibuat Antigravity (commit `8cf7ff6`), direview pemilik, lalu direvisi sesi utama (`e99a4f4`). Sumber: `art/concept/common/` dan `COMMON_NPCS` di `_tools/gen.mjs`.

1. **Klien biasa memakai 40 desain NPC sendiri**, menggantikan aturan lama "klien memakai avatar Roblox standar" (ART.md §7).
   - Figur R15 + kit kostum bersama (dasar, luaran, rambut, topi, aksesori), warna dari `T_Palette_512`, tanpa glow, tanpa alat koleksi.
   - Pembagian: 5 per archetype M1 (Solo Acoustic, Podcast Duo, Garage Duo), sisanya untuk archetype M2.
   - Konsekuensi produksi: setiap NPC butuh pakaian sendiri di Roblox (template Shirt/Pants atau aksesori mesh). Cara pastinya diputuskan saat implementasi M1.
2. **Nama universal, bukan nama Indonesia**, karena game ditujukan untuk pasar global (pemilik). 40 nama depan umum; dicek tidak sama dengan nama anggota band istimewa mana pun. Bukan nama panggung musisi terkenal.
3. **Wajah sederhana orisinal** dengan 3 ekspresi (`smile`, `calm`, `open`), dipasang sebagai decal di kepala. Mata memakai titik terang supaya terbaca di semua warna kulit.
4. **Warna kulit netral alami**, 6 nada (`COMMON_SKIN_TONES` S1–S6), diatur lewat body colors Roblox, bukan lewat palet tekstur.
5. Anggota band istimewa tetap abu-abu tanpa wajah (D14 dan seterusnya). Aturan ini tidak berubah.
6. **Klien biasa tidak memakai label grade** (pemilik: "Ya, hapus label"). Grade hanya untuk band istimewa dan alat koleksi (D16–D17). Warna `#968E84` tetap dipakai, tetapi sebagai warna kartu klien biasa di UI (`CLIENT_CARD` di `gen.mjs`), bukan sebagai grade. Lembar `common_grade_kit.svg` diganti nama menjadi `common_kit.svg`.

---

## 2026-12-24 — D29. Pengaman sesi pertama dan playtest gabungan M0 + M1

Diputuskan sesi utama saat audit gelombang D; pemilik boleh membatalkan. (D28 ada di cabang `main`.)

1. **Gitar akustik didahulukan.** Sebelum sesi pertama selesai, pembelian yang menyisakan Cash kurang dari harga gitar ditolak (`economy.firstPurchase`). Alasan: tanpa gitar tidak ada klien yang bisa dilayani, sehingga pemain tidak punya pemasukan dan buntu permanen.
2. **Sesi pertama hanya bisa dimulai saat semua alat klien sampai ke speaker.** Setelah itu pemain bebas memulai dengan studio yang belum beres, dan dibayar rendah. Alasan: tutorial tidak boleh "tamat" tanpa pernah menyambung kabel.
3. **Playtest M0 digabung ke `PLAYTEST_M1.md`.** Pertanyaan gerbang M0 (Q3–Q5) dijawab dengan build M1, karena sistem kabelnya sama.

---

## 2026-12-24 — D31. Model 3D dipasang di game

Diminta pemilik ("Ya, pasang"). Rincian teknis diputuskan sesi utama; pemilik boleh membatalkan. (D28 dan D30 ada di cabang `main` dan `art-3d-blender`.)

1. **Model hanya tampilan.** Balok dari config tetap menjadi lapisan tabrakan, sentuh, dan jangkauan, tetapi tidak terlihat. Kalau folder `Assets` tidak ada di place, balok itu muncul lagi sebagai greybox.
2. **Folder `Assets` ada di place Studio, bukan di repo.** Cara mengimpornya: `art/blender/README.md` di cabang `art-3d-blender`. Saat server mulai, folder dipindah ke ServerStorage supaya klien tidak memuat seluruh pustaka.
3. **Alat diperbesar 1,25–2,4 kali** dari ukuran di konsep (`deviceVisuals.scale`). Pada ukuran asli, colokan mixer dan power strip terlalu kecil untuk disentuh di HP.
4. **Colokan berjajar di panel kecil di depan alat**, bukan di posisi `PORT_*` pada model. Banyak port asli ada di belakang alat dan tidak terlihat dari Rack view. `ports.json` tetap disimpan untuk dipakai nanti.
5. **Tier alat mengikuti tahap studio** tempat alat dipasang: Garage Booth = T1, Practice Room = T2 (D8).
6. **Arah plot dibetulkan.** Greybox lama terbalik kiri-kanan dari D25; sekarang x = 0 ada di kiri dilihat dari jalan.
7. **NPC klien memakai model `CH_*`** (D28). Gerakannya dibuat kode di klien, bukan animasi Roblox, karena modelnya mesh terpisah tanpa rig.

---

## 2026-12-24 — D32. HUD baru bergaya perangkat studio

Desain diminta dan disetujui pemilik ("Pasang ke game"). Sumber desain: file Figma di `art/concept/README.md`, halaman "HUD game (UI)". Rincian teknis diputuskan sesi utama; pemilik boleh membatalkan.

1. **Gaya:** panel arang dan muka krem dari `T_Palette_512` (D9), aksen Amber. Nama klien ditulis di label selotip, skor sinyal memakai jarum VU dengan zona hijau mulai dari `targetSignal` klien.
2. **Font:** Titillium Web untuk semua teks, Permanent Marker hanya untuk label selotip. Keduanya font bawaan Roblox.
3. **Tanpa unggahan gambar.** Ikon dan jarum digambar dengan `Path2D`. Gambar alat dan klien adalah `ViewportFrame` berisi model dari folder `Assets`; server menyalin model yang diperlukan ke `ReplicatedStorage.UiModels` (`UiModelService`, daftar di `shared/ui/UiModels`). Kalau `Assets` tidak ada, kotak gambarnya kosong.
4. **Skala:** ukuran ditulis dalam piksel desain (bingkai ponsel 844 × 390) lalu dikalikan satu angka menurut layar. HUD disusun ulang saat ukuran layar atau mode kamera berubah. Tombol tetap minimal 44 px.
5. **Perubahan perilaku:**
   - Kualitas kabel dipilih langsung (`Basic` / `Premium`). `Premium` terkunci sampai pemain punya minimal satu kabel premium; sebelumnya tombolnya bisa dipilih tetapi diam-diam memakai kabel biasa.
   - "View: Free" menjadi "Walk".
   - Baris alat menampilkan status singkat (`Plug in`, `No power`, `No output`, `Place it`, `Not owned`, `Live`), bukan skor per alat.
   - Snapshot `SignalState` mengirim `archetypeId`, bukan `clientName`.
6. **Tidak diubah:** panel Shop, Clients, dan Placement.
7. **Sudah diperiksa di Studio (24 Des 2026, simpanan tiruan):**
   - Desktop dan iPhone XR (simulator): tutorial langkah 1–6 sampai dibayar (Cash 50 → 102, Rep +1), semua status baris alat, jarum, banner "is here" → "is ready" → bermain, dan kabel premium (beli di Rep 3, gembok hilang, sambung ulang dengan ketukan, skor 55 → 59).
   - Sampai langkah menyambung kabel: Samsung Galaxy S22 Ultra (tinggi 360), iPhone 7, iPhone 13, dan tablet 960 × 600. Tidak ada teks terpotong; di Rack semua colokan bebas dari HUD walau dua banner dan satu pesan tampil bersamaan.
   - **Diperbaiki dari uji ini:**
     - Mode ringkas ditentukan dari layar sentuh dan tinggi layar, bukan `KeyboardEnabled`. Nilai itu bisa berubah di tengah permainan, sehingga bar kabel hilang di Rack.
     - Alat yang sudah tersambung tetapi berhenti di mixer berstatus `No output`, bukan `Plug in`.
     - Di HP, pesan muncul di bawah banner, bukan di atas bar kabel, karena di sana ia menutupi colokan mic dan gitar.
     - Sudut kamera Rack di HP dihitung dari letak bar kabel dan slot sumber, bukan angka tetap.
     - Gambar Clients dan Shop memendek di layar 360 px supaya tombol Walk tidak tertindih tombol lompat.
   - Practice Room di HP: kamera Rack juga digeser ke tengah ruang antara kartu klien dan kolom tombol, karena kartu menutupi speaker kiri.
   - **Belum diperiksa:** HP sungguhan.
   - Selama klien bermain, langkah terakhir tutorial menulis "They're playing! You get paid when the song ends." (`playingText`).

## 2026-12-24 — D33. Perilaku saat Roblox gagal memuat atau menyimpan

Diputuskan sesi utama (kriteria M1 "termasuk kasus gagal simpan"); pemilik boleh membatalkan.

1. **Permainan jalan terus dari memori.** Pemain tidak dikeluarkan saat simpan gagal.
2. **Simpan yang gagal dicoba lagi tiap 30 detik.** ProfileStore sendiri baru mencoba lagi pada auto-save berikutnya (5 menit).
3. **Pemain diberi tahu** lewat remote `SaveNotice`: memuat lambat, gagal simpan, dan saat pulih. Pesan gagal simpan diulang setiap percobaan yang gagal, karena keluar saat itu yang berisiko menghilangkan progres.
4. **Masuk lagi ke server yang sama menunggu simpanan terakhir selesai.** Tanpa ini ProfileStore memuat data lama dan membuang simpanan itu.
5. **Batas:** kalau server mati selama gangguan, perubahan sejak simpanan terakhir yang berhasil tetap hilang.

## 2026-12-24 — D34. Bermain sebagai karakter, kabel ditarik

Dasar: pemilik mencoba sendiri dan melaporkan dua hal: kabel mic dan gitar tidak bisa disambung, dan "saya harusnya bermain sebagai player (bukan pov terbang)". Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Tampilan utama = kamera orang ketiga di belakang karakter.** Pemain muncul di promenade menghadap studio pertama. Kamera rak (GDD 10.2) sekarang hanya close-up untuk menyambung kabel.
2. **Tombol tampilan menulis apa yang akan terjadi:** `Wire` membuka close-up, `Walk` menutupnya. Berjalan juga menutupnya. (Mengganti D32 poin 5: dulu tombol menulis tampilan yang sedang aktif.)
3. **Kabel ditarik dari colokan ke colokan,** atau ketuk satu lalu ketuk yang lain. Tidak ada batas waktu tekan; batas lama 0,35 detik membuang ketukan tanpa pesan.
4. **Toleransi meleset:** ketukan menempel ke colokan terdekat (26 px mouse, 40 px jari, 16 px kalau tepat di badan alat). Saat memegang kabel, hanya colokan yang cocok yang dihitung, dan melepas kabel di atas alat memilih colokan pertama yang cocok.
5. **Kabel tetap di tangan kalau meleset,** dan terlihat dari colokan ke kursor. Ketuk colokan asalnya untuk melepas.
6. **HUD mengikuti studio yang dimasuki pemain.**
7. **Diuji di Studio (24 Des 2026, simpanan tiruan):** 12 kasus ketuk dan tarik (lambat, meleset, salah colokan, terbalik) lewat fungsi input yang sama di desktop, iPhone 7, dan Galaxy S22 Ultra; ditambah ketuk lama, cabut, dan tarik dengan mouse asli di desktop. **Belum diuji:** jari sungguhan di HP.

## 2026-12-24 — D35. Awal permainan, kabel, dan kursor

Dasar: empat masukan pemilik setelah main sendiri: (1) tahap awal terlalu cepat, pemain harus memilih lokasi plot dulu, baru diberi modal untuk pembelian pertama; (2) kabel harus berbentuk kabel; (3) saat zoom penuh kursor terkunci, Alt harus membuka mode kursor; (4) bangunan di sebelah studio pertama belum boleh ada. Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Memilih plot.** Pemain baru muncul di jalan di antara 6 lahan kosong. Ia berjalan atau memakai panah untuk pindah, lalu `Build here`. Server yang membagi plot. Pemain lama langsung ke plot yang dipilihnya dulu; kalau plot itu dipakai orang lain di server itu, ia mendapat plot kosong lain.
2. **Modal awal 400 Cash,** diberikan sekali saat plot pertama diklaim. Garage Booth kosong: `starterKit` (D27 K3) dihapus, dan pemain membeli mic, gitar, mixer, speaker, dan power strip sendiri (total 360). Selama kelimanya belum lengkap, pembelian lain yang membuat modal tidak cukup ditolak.
3. **Klien pertama datang setelah kelima alat terpasang,** bukan 5 detik setelah masuk.
4. **Tutorial menjadi 7 langkah.** Langkah beli dan pasang menampilkan hitungan, misalnya (2/5).
5. **Lobi dan toko dibangun bersama Practice Room (tahap 2).** Sebelumnya tempat itu lahan kosong. Hologram studio berikutnya dihapus; papan DIJUAL tetap ada. (Mengubah D24 dan D25: di tahap 1 lahannya sama, bangunannya belum ada.)
6. **Kabel berupa tabung padat** dengan kepala colokan 3D (`SM_Plug_*`): keluar dari colokan, jatuh ke lantai, memutari alat, lalu naik ke colokan tujuan. Warna mengikuti jenis colokan; kabel premium lebih tebal. Bentuknya dihitung `shared/signal/CablePath`.
7. **Mode kursor.** Saat zoom penuh, Alt membebaskan kursor dan Alt lagi menguncinya. Kursor juga bebas selama toko, daftar klien, pemilih plot, atau close-up kabel terbuka. Tombol Windows/Command diterima juga, karena keyboard yang ditukar (misalnya lewat PowerToys, seperti di laptop pemilik) mengirim Alt sebagai tombol itu.
8. **Simpanan versi 2.** Simpanan versi 1 yang sudah pernah menyelesaikan satu sesi tetap utuh dan tidak mendapat modal lagi. Yang belum pernah, mulai dari awal dengan pembukaan baru.
9. **Diuji di Studio (24 Des 2026, simpanan tiruan):** desktop dan Galaxy S22 Ultra (simulator), termasuk plot di seberang jalan, permintaan klaim yang tidak sah, 12 kasus kabel, pembelian Practice Room, dan pemain lama yang kembali. Mode kursor diukur lewat Windows: terkunci = kursor dikurung 1 × 1 piksel, setelah Alt = bebas. **Belum diuji:** dua pemain berebut plot yang sama, dan HP sungguhan.

## 2026-12-24 — D36. Penempatan bebas, klien berjalan, kota, dan Music Store

Dasar: enam masukan pemilik setelah main sendiri. Poin 1 dan 2 permintaan pemilik. Rincian lain diputuskan sesi utama; pemilik boleh membatalkan.

1. **Music Store terpusat (ide pemilik; sudah dibangun, lihat D37).** Satu gedung toko bersama di kota menggantikan daftar Shop.
   - Pemain berjalan kaki ke sana atau menekan tombol teleport. Tiap jenis barang punya section sendiri, dan gambar barangnya harus terlihat saat membeli.
   - Desain dibuat sesi Figma dari prompt `HANDOFF_MUSIC_STORE.md`: cabang `art-2d-concepts`, commit `e784358`, ringkasan di `art/concept/music-store/README.md` cabang itu. Menurut ringkasan itu, denah dan bentuk gedung sudah disetujui pemilik; interior, perabot, dan UI menunggu review pemilik.
   - Tempat: lahan 64 × 64 di ujung barat jalan (plaza di D25). Saat gedung dibangun, jalan dan pohon kota di ujung itu harus digeser. Practice Room tidak dijual di toko.
   - Sampai toko itu ada, daftar Shop tetap dipakai dan sekarang bergambar. (Daftar itu dihapus di D37.)
2. **Sesi klien 20 detik** (sebelumnya 45, D27 K7). Bayaran per sesi tidak diubah, jadi Cash per menit naik kira-kira dua kali. Periksa saat playtest.
3. **Klien berjalan dan mengantre.**
   - Klien keluar dari gedung "City Station" di samping plot, lewat trotoar dan gerbang, lalu berdiri di antrean `WAIT HERE` di promenade. Tidak ada yang muncul atau hilang di depan pemain.
   - Klien boleh diterima saat masih berjalan. Sesi baru bisa dimulai setelah ia sampai di studio.
   - Di studio ia berdiri di belakang mic kalau ada tempat, kalau tidak di lantai kosong terdekat, dan berjalan memutari alat.
   - Setelah selesai, ditolak, atau bosan menunggu, ia pulang ke stasiun. Kesabaran dihitung sejak sampai di antrean.
   - Server hanya mengirim jalur dan waktu mulai; gerakannya dihitung di layar tiap pemain.
4. **Penempatan alat bebas** (mengganti D27 K3; titik slot dihapus).
   - Alat boleh di mana saja di lantai studio dan diputar per 15 derajat. Batasnya: di dalam ruangan, tidak menimpa alat lain, dan 4 stud di belakang pintu tetap kosong. Karpet boleh di bawah alat, poster menempel ke dinding terdekat.
   - Tombol baru **Gear** berisi barang yang belum dipasang dan alat yang sudah berdiri di studio itu. Memindahkan alat tidak mencabut kabelnya.
   - Kabel memutari semua alat di lantai, tiap kabel di jalurnya sendiri. Jalur kabel belum bisa dibentuk sendiri oleh pemain.
   - Close-up bisa diputar (tarik), didekatkan (roda mouse atau cubit), dan otomatis memuat semua colokan di bagian layar yang kosong.
   - **Simpanan versi 3.** Alat di slot lama tetap di tempatnya, atau bergeser sedikit kalau aturan baru memintanya. Kabel tetap tersambung.
5. **Ruangan berikutnya terlihat dan bisa dibeli di lahannya.** Lahan sebelah menampilkan garis bentuk ruangan, papan harga dengan kemajuan pemain, dan lingkaran tempat menahan E (atau mengetuk di HP) untuk membangun. Setelah tutorial, HUD menampilkan target yang sama, dengan tombol `Build it` saat syaratnya terpenuhi.
6. **Suasana kota** dibuat dari part dan terrain tanpa aset impor: pohon, semak, bukit, gedung latar, trotoar, lampu jalan, zebra cross, bangku, dan langit. Lahan kosong berumput dan berpohon. Pohon jalan dijauhkan dari tengah plot supaya kamera tidak terhalang.
7. **Diuji di Studio (24 Des 2026, simpanan tiruan):**
   - Desktop dengan mouse asli: pilih plot, beli dan pasang 5 alat, sambung kabel, pindah dan putar alat bersama kabelnya, tempat terlarang ditolak, satu sesi penuh sampai dibayar, tolak klien, dan membangun Practice Room di lahannya.
   - Galaxy S22 Ultra dan iPhone 16 (simulator): seret, ketuk, putar, pasang, tarik kabel, dan putar pandangan dengan jari.
   - 196 tes lulus. Bagian kota berisi sekitar 2.300 part; di laptop pemilik tetap 60 fps.
   - **Belum diuji:** HP sungguhan (kelancaran dan cubit dua jari), dua pemain sekaligus, dan simpanan lama asli di DataStore (pindahannya diuji lewat tes otomatis).

## 2026-12-24 — D37. Music Store dibangun

Dasar: pemilik menyetujui desain Figma dan meminta tokonya dibangun. Acuan: `art/concept/music-store/` di cabang `art-2d-concepts` (commit `96ad042`). Rincian di luar desain diputuskan sesi utama; pemilik boleh membatalkan.

1. **Satu gedung bersama di ujung barat jalan,** lahan 64 × 64, di antara plot 1 dan plot 4. Dindingnya bata, atapnya kaca, pintunya menghadap jalan. Semuanya dibuat dari part dengan ukuran dari desain, tanpa aset impor (sekitar 470 part).
2. **Alat, kabel, dan dekorasi hanya bisa dibeli di toko.** Server menolak pembelian kalau karakter pemain tidak ada di lahan toko. Practice Room tetap dibeli di lahannya.
3. **Dua cara ke toko:** jalan kaki, atau tombol **Music Store** di HUD. Di toko tombol itu menjadi **Back to studio**. Perpindahan ditutup tirai singkat, dan server yang memilih tujuan serta memindahkan pemain. Pemain yang memegang kabel atau alat harus menyelesaikannya dulu.
4. **Dua cara membeli:** dekati atau ketuk satu barang untuk membuka kartunya, atau tekan **Browse** di sebuah section untuk melihat isinya. Dari situ section lain bisa dibuka lewat tab. Setiap barang bergambar 3D dan menunjukkan harga, syarat reputasi, atau "Coming soon".
5. **Toko kecil 12 × 12 di plot dihapus** (sesuai desain). Lobi tahap 2 dibangun ulang dari part tanpa toko itu.
6. **Stasiun barat pindah ke belakang toko,** di sisi plot 4. Klien plot 1 dan plot 4 yang datang dari barat keluar dari sana.
7. **Berbeda dari desain:**
   - Kartu barang terbuka pada jarak 4,5 stud, bukan 6. Dengan 6, tombol Browse hampir tidak pernah terlihat.
   - Barang dipajang sedikit lebih besar daripada di lembar desain, supaya terbaca dari kamera orang ketiga.
   - Label harga muncul dalam jarak 20 stud, dan nama kabel di label dipendekkan.
   - Tombol **Gear** (D36) tetap ada di HUD studio. Di toko hanya ada Clients dan Back to studio.
   - Di layar HP panel section dimulai di kanan tombol bawaan Roblox. Kalau layar terlalu sempit, tombol HUD di kanan disembunyikan selama panel terbuka.
8. **Pengaman ketukan (`client/ui/Taps`).** Di Studio 0.750, tombol yang baru digambar kadang terlihat normal tetapi tidak menerima klik, misalnya seluruh HUD setelah pulang dari toko. Penyebabnya di mesin Roblox: tombol itu tidak ada di `GetGuiObjectsAtPosition`. Modul ini memeriksa setiap tombol baru dan memasang ulang bingkainya kalau tidak terdaftar.
9. **Diuji di Studio (24 Des 2026):**
   - Desktop dengan mouse asli, tanpa kode uji: pilih plot, ke toko, beli kelima alat awal, pulang, pasang satu alat.
   - Dengan simpanan tiruan: pembelian di luar toko ditolak, semua section, kabel premium, pesan saat memegang kabel atau alat, lobi tahap 2, serta klien untuk plot 1 dan plot 4 dari kedua arah.
   - Simulator iPhone 7, iPhone 16, dan iPad Air: HUD, kartu, dan panel section.
   - Dua pemain di satu server lokal: rebutan plot yang sama (satu menang, yang lain mendapat pesan), jalan kaki dari plot 1 dan plot 4 sampai ke dalam toko (±20 detik), belanja dan teleport bersamaan, lalu satu pemain keluar dan plotnya kosong lagi.
   - 360 panggilan dengan isi aneh ke 12 remote: tidak ada error di server, Cash dan reputasi tidak berubah.
   - 205 tes lulus.
   - **Belum diuji:** HP sungguhan. Apakah masalah di poin 8 juga terjadi di aplikasi Roblox, bukan hanya di Studio, belum diketahui.

## 2026-12-24 — D38. Rencana Milestone 2 (K1–K10)

Disetujui pemilik ("Setuju semua"). Rincian dan alasan: `PLAN_M2.md` §1.

1. **K1 — Playtest M1 dengan 3–5 orang dilakukan sebelum gelombang B.** Gelombang A boleh jalan lebih dulu.
2. **K2 — Satu klien aktif per studio,** semua studio boleh jalan bersamaan.
3. **K3 — Band datang sebagai rombongan 2–4 orang** dan memakai satu tempat antre.
4. **K4 — Alat baru dibuat balok polos dulu,** modelnya menyusul per gelombang.
5. **K5 — Daftar alat M2 dipangkas:** tanpa DI box, pedal, preamp, dan headphone. Controller memakai kabel TRS, dan monitor studio berupa speaker aktif. Ini mengubah D11 poin 5 dan ART §7.3.
6. **K6 — Spesialisasi per studio** terbuka saat Band Room dibeli. Pilihan pertama gratis, menggantinya 20% harga studio.
7. **K7 — Staf (Teknisi dan Resepsionis)** dibayar sekali dengan Cash dan direkrut di lobi.
8. **K8 — Harga awal:** Band Room 6.000, Recording Studio 25.000, Pro Studio 90.000. Angkanya disetel dengan simulator dan data playtest.
9. **K9 — Quest:** 3 harian dan 1 mingguan, berganti pukul 00.00 UTC.
10. **K10 — Simpanan versi 4** saat spesialisasi, staf, dan quest masuk. Simpanan versi 3 tetap utuh.

## 2026-12-24 — D39. Beberapa studio sekaligus (M2 gelombang A)

Rincian diputuskan sesi utama saat mengerjakan; pemilik boleh membatalkan.

1. **Baris studio di HUD.** Muncul di atas kartu klien begitu pemain punya dua studio. Tiap tombol berisi nama studio dan keadaannya: Free, Coming in, Low signal, Ready, atau sisa waktu sesi. Mulai studio keempat, tombolnya memakai nomor.
2. **Mengetuk studio memindahkan pemain ke dalam pintunya,** karena studio terjauh butuh 8 detik jalan kaki dan sambungan kabel hanya bisa dari dekat. Mode Wire tetap terbuka dan ikut pindah.
3. **Klien diarahkan ke studio yang tepat.** Tombol Accept memilih studio kosong yang punya alatnya, dan mendahulukan studio yang sedang dilihat. Daftar klien menyebut tujuannya.
4. **Klien datang lebih sering kalau studionya lebih banyak:** 25 detik dibagi jumlah studio, paling cepat 6 detik.
5. **Antrean tidak boleh macet.** Kalau tidak ada klien di antrean yang bisa dilayani studio kosong, klien berikutnya pasti bisa. Ditemukan lewat simulator: tanpa aturan ini, pemain yang tidak pernah menekan Decline baru membuka Practice Room di menit ke-41. Dengan aturan ini di menit ke-16.
6. **Simulator ekonomi `tools/pace`** memainkan game dengan aturan dan config asli, tanpa Roblox. Kecepatan tangan pemainnya masih dugaan (`HANDS`), jadi hasilnya dibaca sebagai perkiraan. Hasil sekarang, rata-rata 8 kali main selama 60 menit:

   | | Satu klien dalam satu waktu (M1) | Satu klien per studio (M2) |
   |---|---|---|
   | Cash per menit, 15 menit terakhir | 143 | 222 |
   | Sesi selesai | 95 | 137 |

7. **Daftar klien dan alat lebih lebar di HP kecil.** Di iPhone 7 teks kebutuhan klien sebelumnya terpotong.
8. **Yang perlu disetel di gelombang B:** reputasi pemain di simulator mencapai ratusan dalam satu jam, padahal syarat tertinggi sekarang 12. Syarat studio dan klien baru harus memakai skala itu.
9. **Diuji di Studio:** desktop dengan mouse asli dan simulator iPhone 7. Dua sesi berjalan bersamaan dan masing-masing dibayar satu kali, pindah studio saat berjalan dan dari mode Wire, permintaan yang tidak sah ditolak, dan pemain baru dengan satu studio melihat HUD seperti semula. 221 tes lulus. **Belum diuji:** HP sungguhan dan lebih dari dua studio.

## 2026-12-24 — D40. Staf lobi (K7), dikerjakan sebelum gelombang B

Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Staf dimajukan dari gelombang D.** Gelombang B masih menunggu playtest (K1), sedangkan staf tidak bergantung pada band atau alat baru, dan lobi sudah ada sejak Practice Room. Pemain baru tidak bertemu staf dalam 15 menit pertama, jadi hasil playtest tidak terpengaruh.
2. **Direkrut di meja lobi,** dibayar sekali. Sesudahnya bisa di-**Pause** dan di-**Resume**. Yang sedang bekerja berdiri di lobi.
   - **Omar, Teknisi, 1.800 Cash:** memasang kabel untuk setiap klien yang diterima, 2 kabel per detik, satu studio dalam satu waktu. Ia hanya mencabut kabel yang menghalangi atau yang kalah bagus dari kabel premium milik pemain. Kabel yang sudah benar tidak disentuh.
   - **Clara, Resepsionis, 3.000 Cash:** menerima klien yang sudah sampai di antrean dan memulai sesi kalau sinyalnya mencapai target. Satu tindakan tiap 15 detik.
   - Omar dan Clara sebelumnya NPC klien (`c10`, `c05`, D28). Mereka tidak datang sebagai klien lagi.
3. **Main sendiri harus tetap paling untung** (GDD 7.4). Versi pertama Resepsionis menghasilkan lebih banyak tanpa pemain daripada main aktif, jadi temponya diperlambat. Hasil `tools/pace`, dua studio, 15 menit terakhir dari 90 menit:

   | | Cash per menit |
   |---|---|
   | Staf bekerja, pemain pergi | 150 |
   | Main aktif tanpa staf | 235 |
   | Main aktif dengan staf | 258 |

   Dengan 3–5 studio, satu Resepsionis tidak akan cukup. Tingkatan staf diputuskan di gelombang D.
4. **Klien hanya ditawarkan ke studio yang benar-benar bisa melayaninya** (`clients/Fit`). Sebelumnya cukup alatnya ada. Contoh yang buntu: mixer 4 channel tidak punya colokan untuk gitar akustik kecuali lewat amp, tetapi klien Solo Acoustic tetap bisa diterima, dan klien yang sudah diterima tidak bisa disuruh pulang. Sekarang daftar klien menulis alasannya, misalnya "no input for the Acoustic Guitar", "no speaker", atau "no free socket".
5. **Simpanan versi 4** berisi staf. Spesialisasi dan quest masuk ke versi yang sama selama game belum dirilis. Simpanan versi 3 tetap utuh.
6. **Diuji di Studio:** rekrut keduanya, Teknisi menyambung kedua studio dari nol, dua sesi berjalan dan dibayar tanpa disentuh, Pause, dan permintaan tidak sah ditolak. Tampilan panel dan prompt juga dicek di simulator iPhone 7. 242 tes lulus, termasuk 180 sambungan acak yang harus bisa dibereskan Teknisi. **Belum diuji:** HP sungguhan, dan staf setelah keluar lalu masuk lagi (hanya lewat tes simpanan).

## 2026-12-24 — D41. Quest harian dan mingguan (K9), dikerjakan sebelum gelombang B

Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Dimajukan dari gelombang E,** karena tidak bergantung pada playtest atau alat baru. Quest baru muncul setelah pemain punya Practice Room, jadi 15 menit pertama (dan hasil playtest) tidak berubah.
2. **3 quest harian dan 1 mingguan** dari daftar di `config/quests`. Jenisnya: menyelesaikan sesi, mendapat Cash dari klien, sesi berperingkat "great", dan melayani satu jenis klien. Quest klien hanya meminta klien yang bisa dilayani pemain.
3. **Berganti pukul 00.00 UTC (07.00 WIB),** mingguan setiap Senin. Quest seorang pemain sama di semua server pada hari yang sama.
4. **Tidak ada yang hilang.** Quest yang selesai tetapi belum diklaim dibayar otomatis saat berganti.
5. **Hadiah dan target Cash naik mengikuti studio tertinggi** (× 1, 2, 4, 8, 14). Di tahap Practice Room, satu quest harian memberi 400 Cash dan 3 reputasi, yang mingguan 5.000 Cash dan 15 reputasi.
6. **Disetel dengan `tools/pace`.** Target awal mingguan selesai dalam 27 menit bermain, jadi dinaikkan. Sesi yang dijalankan staf ikut dihitung.
7. **Tombol papan klip** di kiri tombol Clients, dengan angka quest yang siap diklaim. Disembunyikan di mode Wire dan di toko.
8. **Diuji di Studio:** hitungan dari sesi nyata, klaim, ganti hari dengan pembayaran otomatis, dan permintaan tidak sah ditolak. Tampilannya dicek di desktop dan simulator iPhone 7. 256 tes lulus. **Belum diuji:** ganti hari sungguhan (dites dengan memundurkan tanggal simpanan) dan HP sungguhan.

## 2026-12-24 — D42. Band Room dan band pertama (gelombang B)

Pemilik memutuskan melewati playtest M1 (K1): "lewati playtest, langsung kerjakan Band Room". Risikonya tetap tercatat: kalau orang lain ternyata tidak suka menyambung kabel, band harus ikut dirancang ulang. Playtest masih perlu dilakukan. Rincian di bawah diputuskan sesi utama; pemilik boleh membatalkan.

1. **Studio 3, Band Room:** 6.000 Cash dan reputasi 150, ukuran 32 × 28, di lahan kiri. Dindingnya balok beton berusuk sampai modul dari ART2D ada.
2. **Lima alat baru:** drum kit (700), bass (250), keyboard (350), mixer 8 channel (800), dan power strip 6 soket (100), semuanya terbuka di reputasi 150. Bentuknya disusun dari balok sederhana (`ui/StoreProps`) dan otomatis diganti begitu model `SM_…_T3` diimpor.
3. **Colokan mixer 8ch diubah menjadi 5 XLR, 1 Hi-Z, 2 line** (rencana: 4, 2, 2). Cover Band butuh 5 colokan mic, 3 untuk drum dan 2 untuk penyanyi, jadi dengan rencana lama band itu tidak pernah bisa main. Nama port tetap `in1`–`in8`. Perintah untuk ART2D sudah diperbaiki.
4. **Drum kit punya 3 kabel.** Alat ini baru dihitung siap kalau ketiganya sampai ke speaker, tetapi jarum sinyal naik di setiap kabel.
5. **Tiga band:** Punk Trio (170 Cash, reputasi 150), Cover Band (200, reputasi 250), dan Metal Four-piece (230, reputasi 400). Kabel terbanyak 14, termasuk daya.
6. **Rombongan (K3).** Anggota berjalan berurutan, memakai satu tempat antre, dan masing-masing berdiri di belakang alatnya. Drummer dan pemain keyboard punya gerakan sendiri. Roster hanya punya 3 NPC Metal, jadi bassisnya dipinjam dari band lain. Band yang sedang ada di plot tidak datang dua kali bersamaan.
7. **Suggest dan Teknisi melihat satu langkah ke depan:** kabel tidak diarahkan ke amp yang suaranya tidak punya tempat lagi di mixer.
8. **Studio kosong menunjukkan kebutuhan klien yang cocok untuknya,** bukan selalu Solo Acoustic. Band Room kosong menampilkan daftar alat Punk Trio.
9. **HUD:** alat yang sama digabung dalam satu baris ("Guitar ×2", "1/3 in"). Kalau layar tidak cukup tinggi, alat tampil sebagai deretan gambar dengan tanda centang.
10. **Toko:** bagian "Coming soon" menjadi **Drums & Keys**. Mic kondenser dan monitor studio masih "Coming soon".
11. **Harga disetel dengan `tools/pace`** (rata-rata 8 kali main, pemain cekatan):

    | | Menit |
    |---|---|
    | Band Room terbeli | 48 |
    | Alat trio lengkap | 63 |
    | Siap untuk Cover Band | 67 |

    Pendapatan naik dari 226 menjadi sekitar 400 Cash per menit. Target K8 untuk pemain biasa ±1,5 jam; kecepatan tangan di simulator masih dugaan.
12. **Diuji di Studio:** desktop dan simulator iPhone 7. Beli ruangan dari HUD, beli dan taruh alat, band berjalan sampai alatnya, kabel dipasang tangan dan oleh Teknisi, sesi dibayar, dan bagian toko yang baru. Dengan 15 NPC tetap 60 fps di laptop. 268 tes lulus. **Belum diuji:** HP sungguhan, 6 plot penuh dengan band, dan satu band penuh yang disambung tangan di HP. Di iPhone 7 colokan mixer berjarak kira-kira 12 titik; kabel tetap masuk karena memilih colokan terdekat yang cocok, tetapi mencabut kabel yang tepat perlu dicubit (zoom) dulu.

## 2026-12-24 — D43. Gaya studio, Synth Duo, dan Jazz Quartet (gelombang C)

Rincian diputuskan sesi utama di dalam K5, K6, dan K10 yang sudah disetujui; pemilik boleh membatalkan. Di game, spesialisasi disebut **style**.

1. **Dipilih per studio, terbuka saat Band Room dibeli (K6).** Pilihan pertama gratis, menggantinya 20% harga studio dan minimal 500 Cash. Tidak bisa diganti selama ada klien di studio itu. Caranya lewat papan di atas pintu studio, yang juga menunjukkan gaya studio itu ke semua pemain.

   | Gaya | Klien | Bayaran | Efek kedua |
   |---|---|---|---|
   | Rock | Garage, Punk, Cover, Metal | × 1,3 | target sinyal turun 8 |
   | Acoustic | Solo, Jazz | × 1,4 | butuh 2 kenyamanan lebih sedikit |
   | Electronic | Synth | × 1,4 | + 2% per poin sinyal di atas target, maksimal 20% |
   | Podcast | Podcast | × 1,5 | sesi 30% lebih singkat |

2. **Berubah dari rencana:**
   - Efek Electronic semula "satu channel ekstra di mixer". Colokan tambahan yang muncul dan hilang mengikuti gaya akan mencabut kabel pemain saat gaya diganti. Sebagai gantinya, sinyal yang bagus dibayar lebih.
   - Bayaran Acoustic, Electronic, dan Podcast dinaikkan, karena klien yang cocok lebih sedikit daripada Rock.
3. **Klien yang suka gaya studio pemain datang dua kali lebih sering,** dan diarahkan ke studio tempat mereka membayar paling mahal.
4. **Lima alat baru:** mic broadcast (250), mic kondenser (400), synth (350), beat controller (250), dan piano (1.200). Bentuknya balok sederhana sampai modelnya ada (`SM_Mic_Broadcast`, `SM_Mic_Condenser`, `SM_Synth`, `SM_Controller`, `SM_Piano`, mulai T3).
5. **Piano memakai 2 keluaran line, bukan 2 mic.** Dengan mic, Jazz Quartet butuh 6 colokan XLR, padahal mixer 8ch punya 5.
6. **Synth Duo (140 Cash, reputasi 60)** memakai 1 synth, 1 controller, dan 1 mic, bukan 2 synth dan 1 controller (GDD 4.1). Tiga alat line tidak muat di mixer mana pun. Klien ini sudah bisa dilayani di Practice Room. **Jazz Quartet (290 Cash, reputasi 320)** memakai piano, mic kondenser, drum, dan bass.
7. **Aturan alat pengganti:** mic broadcast dan kondenser boleh dipakai klien yang meminta mic dinamis, tidak sebaliknya. Dari beberapa alat yang cocok, klien memakai yang sudah tersambung, lalu yang terbaik.
8. **Suggest dan Teknisi menyisakan colokan speaker untuk mixer.** Sebelumnya piano atau synth bisa disambungkan langsung ke speaker, lalu alat lain tidak punya jalan.
9. **Disimpan di versi 4** (K10): `studios[id].style`.
10. **Disetel dengan `tools/pace`,** pemain cekatan, 15 menit terakhir dari 130 menit. Pemain di simulator sekarang juga menimbang banyaknya kabel yang harus dipindah.

    | Garage / Practice / Band | Cash per menit |
    |---|---|
    | tanpa gaya | 387 |
    | Podcast / Electronic / Rock | 491 |
    | Acoustic / Electronic / Acoustic | 468 |
    | Podcast / Electronic / Acoustic | 466 |
    | Acoustic / Rock / Rock | 465 |

    Tidak ada susunan yang jauh lebih baik. Band Room sekarang terbeli di menit ke-53 (sebelumnya 48), karena pemain di simulator membeli alat Synth Duo dulu.
11. **Untuk gelombang D:** dengan tiga studio, staf yang bekerja sendiri menghasilkan ±430 Cash per menit, lebih banyak daripada main aktif tanpa staf (387) tetapi separuh dari main aktif dengan staf (834). Tingkatan staf perlu menjaga jarak ini.
12. **Diuji di Studio:** desktop dan simulator iPhone 7. Memilih dan mengganti gaya beserta biayanya, permintaan tidak sah ditolak, sesi Jazz Quartet di studio Acoustic dibayar 568 Cash, Synth Duo bermain bersamaan di Practice Room, kelima alat di toko, dan papan yang tembus pandang di mode Wire. 284 tes lulus. **Belum diuji:** HP sungguhan, dan panel toko berisi 5 barang di layar komputer penuh.

## 2026-12-24 — D44. Recording Studio, Pro Studio, Pop Group, dan tingkatan staf (gelombang D)

Rincian diputuskan sesi utama di dalam K7 dan K8 yang sudah disetujui; pemilik boleh membatalkan.

1. **Studio 4 dan 5** di lahan dan ukuran D25:

   | | Harga | Reputasi | Ukuran | Bayaran klien |
   |---|---|---|---|---|
   | Recording Studio | 25.000 | 700 | 40 × 32 | × 1,2 |
   | Pro Studio | 90.000 | 1.500 | 48 × 36 | × 1,5 |

   Pengali bayaran ditambahkan karena tanpa itu Pro Studio hanya menaikkan pendapatan ±10%, terlalu kecil untuk 90.000 Cash.
2. **Ruang kontrol:** sekat rendah berkaca di bagian depan kedua studio, terbuka di tengah. Alat tidak bisa menembus sekat, dan kabel serta klien lewat bukaannya. **Kalau semua mixer dan speaker berdiri di ruang kontrol, sinyal studio naik 5%.**
3. **Perawatan akustik** (`roomFactor`, GDD 3.4): Bass Trap (800) dan Wall Diffuser (700), masing-masing + 3% sinyal, paling banyak + 15%. Bisa dipasang di studio mana pun. Kartu di layar menulis totalnya, misalnya "Room +20%". Ruangan kosong tidak dihukum.
4. **Alat baru:** Studio Monitor (900), Studio Console (6.000, `mixer_16ch`), Backing Player (800), dan Patch Panel (2.500). Bentuknya balok sederhana sampai modelnya ada.
   - **Console punya 14 masukan, bukan 16:** 8 XLR, 2 Hi-Z, 4 line. Deretan 18 colokan terlalu lebar untuk layar HP. 14 cukup supaya alat setiap band tetap tersambung.
   - **Patch Panel** adalah kotak colokan dekat band: 6 XLR dan 2 Hi-Z masuk, 1 line keluar ke mixer, tanpa daya. Dipilih supaya fungsinya berbeda dari Teknisi, yang sudah menyambung otomatis.
5. **Pop Group (650 Cash, reputasi 700):** 4 mic, keyboard, dan backing player. Alatnya sedikit, tetapi target sinyalnya 78, jadi butuh mic bagus, monitor, dan ruangan yang dirawat. Klien ini menyukai gaya Electronic. Pemain keyboardnya dipinjam dari Cover Band, karena roster hanya punya 3 NPC Pop.
6. **Tingkatan staf.** Tingkat 2 terbuka dengan Recording Studio, tingkat 3 dengan Pro Studio. Dibayar sekali di meja lobi.

   | Tingkat | Teknisi | Resepsionis |
   |---|---|---|
   | 1 | 2 kabel per detik | 15 detik per klien |
   | 2 | 4 (8.000 Cash) | 11 (12.000 Cash) |
   | 3 | 8 (30.000 Cash) | 9 (45.000 Cash) |

7. **HUD lima studio:** tombol studio menjadi angka 1–5, selebar 46, supaya tetap minimal 44 px di HP.
8. **Klien datang sampai setiap 4 detik** (sebelumnya paling cepat 6) kalau studionya banyak.
9. **Disetel dengan `tools/pace`,** yang sekarang menerima beberapa kata sekaligus (`staff`, `away`, `stage4`, gaya) dan menghitung waktu kerja Teknisi. Pemain cekatan dengan staf:

   | | Menit di simulator | Target K8 pemain biasa |
   |---|---|---|
   | Practice Room | 16 | ±30 |
   | Band Room | 53 | ±90 |
   | Recording Studio | 105 | ±180 |
   | Pro Studio | 175 | ±300 |

   Perbandingannya hampir sama di keempat studio (0,53–0,6), jadi kurvanya mengikuti target. Pendapatan dengan lima studio dan staf ±2.660 Cash per menit. Staf yang ditinggal sendiri menghasilkan ±1.670, atau 63% dari main aktif. Tanpa merekrut staf, Pro Studio baru terbeli di sekitar menit ke-245 (dihitung sebelum pengali bayaran di poin 1 ditambahkan).
10. **Uji beban:** 6 plot penuh dengan lima studio, 9.336 bagian di plot, dan 83–96 NPC. Di laptop tetap 58–60 fps, dan membangun satu plot penuh 33–50 ms. Ini di Studio dengan plot tetangga buatan, bukan enam pemain sungguhan.
11. **Diuji di Studio:** desktop dan simulator iPhone 7. Metal Four-piece di Pro Studio dan Pop Group di Recording Studio bermain bersamaan dan dibayar, kabel lewat bukaan sekat, gaya, melatih Teknisi, dan tombol lima studio. 301 tes lulus. **Belum diuji:** HP sungguhan, enam pemain sungguhan, membeli studio 4 dan 5 lewat lingkaran bangun (jalurnya sama dengan Band Room), dan melatih staf sampai tingkat 3 di Studio (hanya lewat tes).

## 2026-12-24 — D45. Ringkasan telemetri dan lembar playtest (gelombang E, bagian kode)

Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Satu laporan per sesi main** (`server/lib/SessionReport`): waktu ke tiap langkah dan studio, klien per jenis (datang, diterima, ditolak, pulang, dibayar), kabel, waktu tunggu, uang, jeda terpanjang, dan kegiatan terakhir sebelum keluar. Laporannya tidak berisi nama atau id pemain. Ini menggantikan `PlaytestLog` dari M0.
2. **Keluar lewat dua jalan:** baris `[PlaytestData]` di Output Studio (setiap 5 menit dan saat keluar), dan beberapa event `AnalyticsService`. Roblox hanya menerima event dari game yang sudah dipublikasikan, bukan dari Studio. Event dijumlahkan per sesi supaya tidak melewati batas per menit.
3. **`lune run tools/report`** membaca log Studio di komputer pemilik dan menampilkan semua sesi berdampingan, jadi tidak ada yang perlu disalin dari Output.
4. **Lama bermain disimpan** (`stats.seconds`, simpanan versi 4), supaya waktu ke studio 4 dan 5 benar walaupun dimainkan dalam beberapa kali masuk.
5. **`PLAYTEST_M2.md` menggantikan lembar M0 dan M1.**
6. **Diuji di Studio:** pembukaan sampai klien pertama dibayar, dimainkan skrip, lalu dibaca `tools/report`. 308 tes lulus. **Belum diuji:** event di Creator Hub (butuh game yang dipublikasikan) dan sesi yang lebih lama dari 5 menit.
7. **Belum bisa dikerjakan:** menyetel angka dari data. Itu menunggu playtest dengan orang lain. Petunjuk awal dari satu sesi pemilik sendiri (24 Des, 12 menit, memakai build sebelum ini): beli pertama 37 detik setelah memilih plot, tetapi kabel pertama baru di menit ke-6,3. Bagian belanja dan menaruh alat mungkin terlalu panjang bagi pemain baru.

## 2026-12-24 — D46. Pembukaan dipendekkan, dan laporan playtest yang terpotong diperbaiki

Pemilik memilih "Pendekkan pembukaan" sebelum ada penguji. Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Yang lama adalah menaruh alat, bukan belanja.** Dari log sesi pemilik (D45 poin 7), beli pertama sampai kabel pertama 5,5 menit:

   | Langkah | Detik |
   |---|---|
   | Membeli kelima alat | 64 |
   | Pulang dan menaruh kelima alat | 262 |
   | Kabel pertama setelah itu | 8 |

   Log itu tidak menunjukkan apa yang terjadi selama 262 detik: bingung, menata, atau berhenti sebentar.
2. **Tombol `Set up`** di langkah menaruh alat, di kotak tutorial dan di baris teratas daftar Gear. Sekali ketuk, alat pertama yang belum ditaruh berdiri di tempat yang pas (`economy.firstLayout`), atau di lantai kosong terdekat. Alat yang sudah ditaruh pemain tidak digeser. Menaruh sendiri tetap bisa. Tombolnya tidak muncul di toko, dan server menolaknya setelah sesi pertama.
3. **Belanja tidak diubah.** Pembelian pertama oleh pemain adalah permintaan pemilik (D35), dan hanya 1 menit.
4. **Langkah "This plot is yours" dengan tombol OK dihapus.** Pesannya digabung ke langkah belanja, jadi tutorial 6 langkah. `RequestTutorialAck` dan `tutorial.acks` di simpanan ikut dihapus; simpanan lama tetap terbaca.
5. **`tools/report` menampilkan** lama membeli dan lama menaruh alat secara terpisah, dan kapan `Set up` ditekan.
6. **Perbaikan: laporan sesi yang panjang hilang (D45).** Log Studio memotong setiap baris di 1.023 karakter. Sesi 2,6 menit saja sudah lebih panjang, lalu `tools/report` melewatinya tanpa pesan. Sekarang laporan dicetak dalam beberapa baris pendek dan disatukan lagi. Sesi yang tidak terbaca disebutkan jumlahnya. Laporan dari build sebelum ini tidak terbaca lagi.
7. **Diuji di Studio:** desktop dengan mouse asli dari memilih plot sampai klien dibayar, dengan satu alat ditaruh sendiri dan sisanya lewat `Set up`. Kabel pertama 59 detik setelah beli pertama, tetapi itu dimainkan Claude, bukan pemain baru. Simulator iPhone 7: tampilan dan tombol di kotak tutorial, sementara pembeliannya dijalankan skrip. 319 tes lulus. **Belum diuji:** HP sungguhan, dan pemain yang belum pernah melihat game ini.

## 2026-12-25 — D47. Rencana Milestone 3 (K1–K10)

Disetujui pemilik ("Setuju, mulai"). Rincian dan alasan: `PLAN_M3.md` §1. Yang mengubah keputusan lama:

1. **K1 — M3 dibangun di cabang `m3-prestige` dari `m2-alpha`,** sementara pengujian M2 dikerjakan di akun lain.
2. **K2 — Band istimewa punya jadwal sendiri, terpisah dari antrean.** Klien biasa bisa datang lebih cepat lewat pembelian Robux nanti. Kalau band ikut antrean yang sama, pembelian itu menaikkan peluang band, dan itu dilarang D13.
3. **K5 — Panggung kedatangan dan mobil van (MAP §3, D22) ditunda ke M5.**
4. **K6–K7 — Prestige mengulang studio, alat, staf, Cash, dan reputasi.** Empat kota dibedakan lewat warna dan cahaya.
5. **K8 — Klien dan alat baru per kota ditunda ke M5** (mengubah GDD 6).
6. **K9 — Produk "Reset spesialisasi" (GDD 8.2) tidak dibuat.**
7. **K10 — Simpanan versi 5.**

## 2026-12-25 — D48. Band istimewa datang (M3 gelombang A)

Rincian diputuskan sesi utama di dalam K2–K5; pemilik boleh membatalkan.

1. **17 band** di `config/bands` dengan nama D26 dan model yang sudah diimpor (D30). Tiap band meniru satu jenis klien biasa: alat, target sinyal, dan gaya studio yang disukai sama, bayarannya lebih besar.
2. **Jadwal band (`clients/Encore`).** Setiap 8 menit bermain sejak Practice Room ada satu undian. Waktunya berhenti selama ada band di plot. Modul itu hanya menerima tahap studio, kota, prestige, dan alat yang tersedia. **Jangan pernah menambahkan masukan yang bisa diubah pembelian Robux.**

   | Grade | Peluang per undian | Mulai | Bayaran | Dianggap minimal |
   |---|---|---|---|---|
   | Rare | 32% | studio 2 | × 3 | 70 |
   | Epic | 9% | studio 3 | × 5 | 170 |
   | Legendary | 2,7% | studio 3, di kotanya | × 8 | 230 |
   | Mythical | 0,7% | setelah prestige pertama | × 15 | 350 |

   Kolom terakhir membuat band bergrade tinggi tidak pernah dibayar lebih kecil daripada grade di bawahnya, walaupun alatnya sedikit.
3. **Band pertama pasti datang** 10 menit setelah Practice Room dan selalu Rare. Kalau alatnya belum ada, ia menunggu sampai ada.
4. **Band mendapat tempat antre keempat** dan menunggu 5 menit. Klien biasa tidak terpengaruh: siapa yang datang dan kapan tetap persis sama, dan ini dites.
5. **Hanya pemain yang bisa menerimanya.** Resepsionis melewatinya. Tombol **Decline tidak ada** untuk band, karena letaknya persis di sebelah Accept dan band langka bisa hilang karena salah ketuk.
6. **Tampilan:** pengumuman satu kotak penuh berwarna grade selama 8 detik, dan pesan klien biasa menunggu. Di dunia ada cincin cahaya, lampu sorot, dan pelat grade dengan nama band. Di tampilan Wire cahayanya mati, supaya warna colokan tidak berubah (D17). Band ada di urutan teratas daftar Clients.
7. **Panel info peluang** ada di daftar Clients, muncul sejak studio kedua. Angkanya diambil dari config yang sama dengan undiannya, dan tes membandingkannya dengan 20.000 undian.
8. **Quest:** band dihitung sebagai jenis klien yang ditirunya.
9. **Simpanan versi 5** berisi jam undian dan band yang pernah datang.
10. **Belum dibuat:** peluang Epic lebih besar untuk gaya studio yang cocok (GDD 16.0). Kota dan prestige belum ada, jadi sekarang hanya Copper Howl yang bisa datang di antara band Legendary, dan Tidebell belum bisa.
11. **Dicek dengan `tools/pace`:** ±3 Rare per 75 menit, seperti rencana. Band mempercepat progres 4–5% (Pro Studio di menit ke-196, tanpa band ke-204).
12. **Diuji di Studio:** desktop dan simulator iPhone 7. Band pertama datang lewat undian asli. Legendary dan Mythical dipanggil skrip. Tiga sesi band dibayar (273, 273, dan 2.326 Cash). 337 tes lulus. **Belum diuji:** HP sungguhan, sesi Mythical sampai dibayar, band yang pulang karena tidak diterima (hanya lewat tes), dan undian selama berjam-jam di Studio.

## 2026-12-25 — D49. Koleksi dan pajangan (M3 gelombang B)

Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Satu alat khas per kunjungan,** dengan Cash. Tawarannya berlaku sejak band datang sampai 2 menit setelah mereka bermain. Band yang pulang tanpa bermain membawa pulang tawarannya. Setelah pertunjukan, kartunya terbuka sendiri kalau layar sedang kosong.

   | Grade | Harga | Pasokan | Nilai katalog |
   |---|---|---|---|
   | Rare | 3.000 | 5.000 | 3.000 |
   | Epic | 20.000 | 1.500 | 36.500 |
   | Legendary | 120.000 | 500 | 379.500 |
   | Mythical | 500.000 | 50 | 5.000.000 |

   Nilai katalog = harga × √(5.000 / pasokan) (GDD 16.4), bukan dari harga trading.
2. **Barang pertama pemain berharga 750 Cash** kalau Rare. Menurut `tools/pace`, band pertama yang dijamin datang bertemu pemain yang memegang ±600 Cash. Tanpa harga ini, perkenalan fitur ini hanya memamerkan barang yang tidak terbeli.
3. **Nomor seri** (`server/lib/SerialBook`): satu penghitung per band di DataStore `BandGearSerials_v1`, dinaikkan dengan `UpdateAsync`.
   - Kalau panggilan gagal, nomornya mungkin terlewat, tetapi tidak pernah diberikan dua kali.
   - Kalau isi DataStore rusak, penjualan berhenti. Penghitung tidak mulai lagi dari 1.
   - Dites dengan 6 server tiruan yang berebut 20 nomor.
4. **Pembelian** (`shared/collection/Deal`): Cash baru dipotong bersamaan dengan alat diberikan, setelah nomornya ada. Permintaan ganda, uang yang terpakai di tengah jalan, dan pemain yang keluar tidak pernah membuat pemain membayar tanpa barang. Sesudahnya langsung disimpan.
5. **Pajangan:** 6 pedestal, dan kolam di antara dua jalan masuk khusus untuk alat Mythical. Alat baru langsung berdiri di pedestal kosong yang paling dekat gerbang. Dekati pedestal dan tekan E (atau ketuk) untuk mengganti. Pelat nomor dan nama terlihat pemain lain. Pedestal diperbesar 1,25 kali dan kolam 1,6 kali supaya terbaca dari kamera orang ketiga.
6. **Katalog** ada di Clients → Special bands → Your collection: semua 17 alat, yang belum dimiliki tampil sebagai siluet.
7. **Alat dari band yang belum dikenal server tetap disimpan.** Saat game diperbarui, server lama masih berjalan. Tanpa aturan ini, pemain yang masuk ke server lama kehilangan alat band baru.
8. **Hati-hati di Studio:** kalau **Enable Studio Access to API Services** dinyalakan, pembelian di Studio memakai nomor seri asli. Selama mati, nomornya hanya hitungan sementara.
9. **Dicek dengan `tools/pace`:** pemain yang membeli setiap alat begitu mampu mencapai Pro Studio di menit ke-224, bukan 196. Hitungan ini dibuat sebelum harga khusus di poin 2.
10. **Diuji di Studio:** desktop dan simulator iPhone 7. Rare, Legendary, dan Mythical dibeli dan dipajang; memindah dan menurunkan pajangan; klik ganda di Buy; Cash kurang; dan 486 permintaan aneh ke dua remote baru, yang menghasilkan satu pembelian sah tanpa error. Sesi Mythical dibayar (menutup catatan D48 poin 12). 356 tes lulus. **Belum diuji:** nomor seri di DataStore sungguhan (menunggu versi Private di gelombang D), pajangan dilihat pemain kedua, 6 plot penuh pajangan, dan HP sungguhan.

## 2026-12-25 — D50. Pindah kota, Brand Equity, dan bonus permanen (M3 gelombang C)

Rincian diputuskan sesi utama di dalam K6–K8; pemilik boleh membatalkan.

1. **Syarat pindah tetap 4 studio, reputasi 1.500, dan 300 sesi di kota itu** (K6). Di simulator, reputasi yang menentukan: 1.500 reputasi berarti ±500 sesi bagus, jadi syarat sesi selalu terpenuhi lebih dulu.
2. **Yang hilang:** studio, alat, kabel, staf, Cash, reputasi, dan quest yang sedang berjalan. **Yang tetap:** Brand Equity dan bonusnya, koleksi dan pajangan, band yang pernah datang, statistik, dan tutorial yang sudah selesai. Quest yang sudah selesai tetapi belum diklaim dibayar di kota baru. Klien yang sedang ada di plot pulang tanpa membayar, dan itu ditulis di layar konfirmasi.
3. **Brand Equity = √(pendapatan di kota itu / 1.500),** dibulatkan ke bawah. Pindah secepatnya memberi 7, menyelesaikan seluruh jalur dulu memberi 13.
4. **Bonus** lima cabang, masing-masing 5 tingkat dengan harga 1, 2, 3, 4, dan 5 Brand Equity. Bonus langsung berlaku saat dibeli.

   | Cabang | Per tingkat |
   |---|---|
   | Good name | Cash **dan reputasi** dari klien + 8% |
   | Savings | + 1.500 Cash sekarang juga, dan di awal setiap kota berikutnya |
   | Loyal crew | 1: Omar. 2: Omar tingkat 2. 3: ditambah Clara. 4: Omar tingkat 3. 5: Clara tingkat 2 |
   | Friends in the store | harga alat, dekorasi, dan kabel − 4% (bukan studio) |
   | Word of mouth | jeda antar klien − 5% |

   Reputasi ditambahkan ke **Good name** karena tanpa itu bonus Cash hampir tidak mempercepat kota kedua: pemain sudah punya uangnya, tetapi masih menunggu reputasi. Reputasi tetap bilangan bulat; kelebihannya disebar ke beberapa sesi.
5. **Hasil `tools/pace`** (dua kali main per baris, pindah secepatnya, bonus termurah dulu):

   | | Kota 1 | Kota 2 | Kota 3 |
   |---|---|---|---|
   | Dengan staf | 151 menit | 112 | 109 |
   | Tanpa staf | 206 menit | 119 | – |
   | Dengan staf, tanpa membeli bonus | 150 menit | 147 | – |
   | Dengan staf, menyelesaikan seluruh jalur dulu | 252 menit | 180 | – |

   Band Room terbuka di menit ke-52 di kota pertama dan ke-30 di kota kedua. **Word of mouth** terlemah: yang membatasi pemain cekatan adalah tangannya, bukan jumlah klien. Setel ulang setelah ada data playtest.
6. **Kota** berurutan Rock, Jazz, Electro, Pop. Setelah mengunjungi keempatnya, pemain bebas memilih. Klien yang cocok datang dua kali lebih sering, dihitung sama dengan gaya studio. Kota juga menentukan band Legendary mana yang bisa datang, dan pindah pertama membuka Mythical (D48).
7. **Tampilan kota:** warna aksen plot (lobi, garis antre, lingkaran spawn) dan nama kota di papan gerbang terlihat semua pemain. Langit dan cahaya hanya berubah di layar pemain itu sendiri. Electro City memakai senja, bukan malam: di malam hari kabel hitam di lantai abu-abu sulit dilihat.
8. **Papan NEXT CITY** ada di dinding lobi. Pemain yang sudah pernah pindah mendapat papan itu di lahan kosong sebelum lobinya dibangun, karena bonus dibeli di sana. Layar kota juga terbuka sendiri setelah tiba.
9. **Konfirmasi dua langkah.** Tombol Move yang kedua sengaja pindah tempat, jadi ketukan ganda jatuh di Stay. Pertanyaan dan daftar yang hilang ada paling atas, karena layar ponsel hanya memuat tiga baris.
10. **Pembukaan di kota baru:** tanpa tutorial. Alat klien pertama tetap dilindungi (Cash untuk alat itu tidak bisa habis untuk hal lain), dan daftar Gear menawarkan "Set up everything". Klien datang begitu ada studio yang bisa melayani seseorang, apa pun alatnya.
11. **Simpanan versi 5** berisi kota, sesi dan pendapatan di kota itu, jumlah pindah, Brand Equity, dan bonus. Simpanan versi 4 dianggap berada di Rock City, dan seluruh sesi dan pendapatannya dihitung di sana. Perpindahan di server tidak pernah berhenti di tengah jalan, dan langsung disimpan.
12. **Diuji di Studio:** desktop dan simulator iPhone 7. Rock ke Jazz dan Electro ke Pop; pindah saat klien sedang bermain; klik ganda; kesembilan jenis permintaan ngawur ditolak; pindah lagi langsung sesudahnya ditolak; membeli bonus; harga diskon di toko; Omar dan Clara bekerja tanpa lobi; dan memilih bebas di kota keempat. 377 tes lulus, dan 16 dari 17 aturan yang sengaja dirusak ketahuan oleh tes; yang ke-17 ternyata baris yang tidak berguna dan sudah dihapus. **Belum diuji:** HP sungguhan, warna kota dilihat pemain kedua, simpanan sungguhan setelah pindah (menunggu versi Private di gelombang D), dan orang lain yang memainkan satu kota sampai selesai.

## 2026-12-25 — D51. Pass dan produk Robux (M3 gelombang D, bagian kode)

Rincian diputuskan sesi utama di dalam K9 dan D13; pemilik boleh membatalkan. Id, harga, dan pembuatan pass dikerjakan pemilik dengan `PANDUAN_ROBUX.md`.

1. **Semua ada di `config/robux`.** Id 0 berarti belum dibuat: tidak ditampilkan dan tidak pernah ditanyakan ke Roblox. Tanpa satu id pun, tombol toko tidak ada.
2. **Batas yang dijaga tes:** yang dibeli dengan Robux tidak mengubah band mana yang datang atau seberapa sering, tidak menjual alat band, dan **tidak menambah reputasi atau Brand Equity**. Brand Equity dihitung dari bayaran tanpa 2x Cash dan booster; kalau tidak, mata uang permanen bisa dibeli.
3. **Pass**

   | Pass | Yang dilakukan |
   |---|---|
   | 2x Cash | bayaran klien dua kali lipat |
   | Auto-Patch | kabel dipasang 8 per detik, seperti Omar tingkat 3; mulai setelah sesi pertama, supaya tutorial tetap mengajarkan kabel |
   | Extra Client Spot | satu tempat lagi di antrean klien biasa |
   | VIP Studio | hiasan emas di gerbang, lobi, dan tali antrean, dan tanda VIP di atas kepala |

   Pass tidak pernah disimpan. Roblox ditanya saat pemain masuk, setelah jendela pembelian ditutup, dan setiap 30 detik, jadi free trial dan refund berakhir dengan benar. Kalau Roblox tidak menjawab, keadaan terakhir dipakai sampai pertanyaan berikutnya.
4. **Produk:** tiga paket Cash (5.000, 25.000, dan 120.000), **Hit song** (bayaran + 50% selama 30 menit), dan **Rush hour** (klien dua kali lebih cepat selama 15 menit, dan yang berikutnya langsung datang). Waktu booster hanya berjalan selama pemain bermain, ikut tersimpan, dan bertambah kalau dibeli lagi. "Skip antrean" dari K9 menjadi Rush hour.
5. **Struk (`shared/robux/Receipts`):** nomor pembelian ditulis ke simpanan bersama barangnya. Roblox baru diberi tahu "selesai" setelah simpanan itu benar-benar ada di DataStore. Simpanan yang punya nomor itu tidak pernah dibayar dua kali. Simpanan yang kehilangan nomornya juga kehilangan barangnya, jadi dibayar lagi. Yang diingat 100 nomor terakhir.
6. **Toko** adalah tombol tas di bawah tombol Quests, baru muncul setelah tutorial selesai. Harga diambil dari Roblox di layar pemain, karena harga tiap pemain bisa berbeda. Kartu alat band menampilkan **Get Cash** kalau Cash kurang; toko lalu menaruh paket yang cukup di urutan teratas, dan kartunya kembali setelah pembelian.
7. **Simpanan versi 5** mendapat sisa booster dan nomor pembelian. Keduanya ikut saat pindah kota. Cash dari paket hilang saat pindah, seperti Cash lain, dan layar pindah menulis jumlahnya.
8. **Dicek dengan `tools/pace`** (kata `robux=...`): 2x Cash membuka Pro Studio di menit ke-127, bukan 200. Rush hour dan Extra Client Spot hanya mempercepat 3–4%. Saran harganya mengikuti ini.
9. **Diuji tanpa Studio:** layanan aslinya dijalankan di atas ProfileStore asli dengan Roblox tiruan. Kasusnya: struk datang dua kali, datang sebelum data dimuat, DataStore mati, pemain keluar di tengah jalan, pindah server, pass berakhir, dan Roblox tidak menjawab.
10. **Diuji di Studio** (desktop dan simulator iPhone 7) dengan id palsu dan struk buatan skrip, tanpa menekan tombol beli: toko dan harga dari Roblox, hiasan dan tanda VIP termasuk saat pass berakhir, tempat antre kelima, Auto-Patch memasang kabel, booster berakhir, dan **Get Cash** kembali ke kartu alat dengan tombol Buy aktif. Struk yang sama dikirim tiga kali bersamaan dibayar sekali.
11. **Belum diuji:** jendela pembelian Roblox dan pembelian sungguhan, struk di DataStore sungguhan, dan HP sungguhan. Menunggu id dari pemilik.

## 2026-12-25 — D52. Tutorial menyorot benda yang dituju

Permintaan pemilik setelah mencoba sendiri: tutorialnya kurang menjelaskan. Log percobaannya menunjukkan hal yang sama: 100 detik di Music Store tanpa membeli apa pun. Rincian diputuskan sesi utama; pemilik boleh membatalkan.

1. **Enam langkahnya tetap,** tetapi tiap langkah dipecah menurut keadaan layar pemain (`shared/tutorial/Guide`). Selalu ada satu hal yang harus dilakukan, dan kotak tutorial menjelaskan hal itu beserta alasannya. Contoh: "This is the Power Strip. Nothing works without power. Tap Buy." Aturannya murni dan dites; server tetap yang menentukan langkahnya.
2. **Sorotan** (`client/ui/GuideView`): cincin berdenyut dan gelembung "Tap here" di tombol yang dituju. Sesaat setelah sasaran berganti, bagian layar lain digelapkan. Sorotan tidak menahan ketukan.

   | Langkah | Yang disorot |
   |---|---|
   | Pilih plot | **Build here**, atau panah kalau plotnya sudah terisi |
   | Belanja | **Music Store**, lalu setiap barang di toko, lalu **Buy** |
   | Taruh alat | **Back to studio**, **Set up**, atau **Place** saat memegang alat |
   | Klien | **Clients**, lalu **Accept** |
   | Kabel | **Wire**, lalu dari colokan ke colokan, satu kabel setiap kali |
   | Sesi | **Start session**; setelah klien membayar, kartu tujuan berikutnya |

3. **Benda di luar layar** ditunjuk gelembung "This way" di tepi. Barang yang dituju tidak berganti selama pemain berjalan ke sana.
4. **Daftar yang menghalangi** disorot tombol tutupnya.
5. **Toko:** selama alat klien pertama belum lengkap, hanya kartu barang yang dibutuhkan yang terbuka sendiri. Setelah dibeli, kartunya menutup. Barang lain tetap bisa dibuka dengan ketukan.
6. **Di ponsel** pesan sukses tidak ditampilkan selama tutorial, karena tempatnya sama dengan kotak tutorial. Peringatan dan kesalahan tetap tampil.
7. **Diuji di Studio** dengan mouse sungguhan: tutorial penuh di desktop dan di simulator iPhone 7, dari memilih plot sampai klien membayar. Setelah perbaikan terakhir, putaran penuh diulang di ponsel; di desktop diulang sampai bagian toko. **Belum diuji:** HP sungguhan, dan pemain yang belum pernah melihat game ini. Yang terakhir yang paling menentukan.
8. **Hanya ada di `m3-prestige`.** Playtest M2 di `m2-alpha` masih memakai tutorial lama.

## 2026-12-25 — D53. Revisi 1: peta, ikon, admin, dan ruang tunggu

Daftar permintaan pemilik ada di `REVISI_1.md`. Rincian diputuskan sesi utama; pemilik boleh membatalkan. Atas permintaan pemilik, **tidak ada yang dicoba di Studio**.

1. **Colokan:** kotak garis di sekelilingnya dihapus. Saat kabel dipegang, colokan yang cocok menyala hijau dan yang dipegang jingga. Pelat di belakangnya abu-abu logam supaya colokan hitam tetap terlihat.
2. **Practice Room** 400 Cash tanpa syarat reputasi (tadinya 1.200 dan 10).
3. **Teks:** tidak ada titik di tengah kalimat atau tanda pisah panjang di `src`; dijaga `tests/Texts`.
4. **Bayaran klien** tampil di plat emas (`clients/Quote`): bayaran sesi yang bagus, sudah termasuk bonus kota, pass, dan booster. Semua daftar memakai gaya HUD.
5. **Lari:** Shift, 27 stud per detik (jalan 16). Di HP, tahan stik di tepi. Shift Lock dimatikan karena memakai tombol yang sama.
6. **Admin** (`shared/admin`, `AdminService`): pemilik game, id di `config/admin`, dan siapa pun di Studio. Server memeriksa setiap permintaan. Cash tak terbatas tidak pernah tersimpan. Band yang dipanggil admin tidak mengubah peluang di `clients/Encore`.
7. **Ikon** digambar sendiri (`shared/ui/IconArt`), menggantikan garis Lucide.
8. **Green Room** menggantikan antrean berdiri: dek di samping lobi, tiap tempat satu sofa, meja, dan dua bangku drum. Klien memakai tempat kosong pertama dan tidak bergeser. Kecepatan jalan klien 14 menjadi 15.
9. **Gedung:** 24 parodi bangunan terkenal dari alat musik (`lib/Landmarks`), satu dari tiap jenis, tanpa nama atau logo nyata.
10. **Tepi peta:** pagar berbentuk paranada, dinding tak terlihat setinggi lebih dari 100 stud, dan terowongan di ujung jalan (`lib/Fence`).
11. **Lahan kosong:** celah di belakang stasiun ternyata tidak punya tanah sama sekali; sekarang jadi taman (`lib/Park`). Plot yang belum disewa jadi taman bertema, lahan yang belum dimiliki jadi padang bunga, dan empat sudut kota terisi.
12. **Perpindahan** ke Music Store dan kota lain berupa naik kereta (`ui/Curtain`).
13. **Tambahan:** tombol interaksi "E" dan huruf papan memakai gaya game (`world/Prompts`).
14. **Diperiksa tanpa Studio:** `tests/lib/Offline` menjalankan pembangun peta dan skrip klien dengan tipe Roblox dari Lune. `tests/Map` mencari lubang di tanah dan benda di jalur klien; `tests/Client` memuat semua skrip serta membuka HUD, daftar, dan kereta. `tools/look`, `tools/screen`, dan `tools/icons` menggambarnya.
15. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: terbang, lari, klien duduk dengan model asli, ketukan pada tombol interaksi di layar sentuh, dan kelancaran di HP, karena jumlah bagian peta bertambah banyak.

## 2026-12-25 — D54. Revisi 2: plot bebas, studio nyata, uang yang tumbuh

Daftar permintaan pemilik ada di `REVISI_2.md`. Rincian diputuskan sesi utama; pemilik boleh membatalkan. Atas permintaan pemilik, **tidak ada yang dicoba di Studio**.

1. **Uang** ditulis 950, 1.25K, 3.4M, 7B, 1.2T, Qa, Qi, dan seterusnya (`economy/Money`), selalu tiga angka dan tidak pernah lebih dari yang ada. Harga besar dibulatkan supaya label menyebut seluruh harganya. Dompet menghitung naik atau turun.
2. **Angkanya memang tumbuh.** Klien di studio yang lebih besar membayar 5, 40, 600, dan 10.000 kali lipat; harga studio, alat, dan pelatihan staf mengikuti. Setiap kota berikutnya membuat semua harga dan bayaran 1.000 kali lipat, paling banyak delapan kali. Hadiah quest, alat band, paket Cash, dan ganti gaya ikut tumbuh lewat `economy/Scale`. Menurut `tools/pace` dengan staf: Practice Room menit 9, Band Room 35, Recording Studio 83, Pro Studio sekitar 129. Juta pertama sekitar menit 90, miliar di kota kedua, triliun di kota ketiga.
3. **Brand Equity** dihitung dari bayaran kota itu tanpa kelipatan kotanya, dengan pangkat 0,22 dan bukan akar, supaya angka besar tidak membanjiri bonus. Hasilnya tetap 8 sampai 13 per kota.
4. **Plot** 320 × 140, seluruhnya milik pemain sejak awal. Studio ditaruh, diputar, dipindah, dan dijual sendiri (`plot/Site`, `BuildService`, `BuildController`). Rinciannya di `MAP.md` §8.
5. **Tanpa batas jumlah dan jenis.** Urutan studio dan syarat reputasinya dihapus; batasnya Cash dan luas plot. Studio kedua dari jenis yang sama lebih mahal, lalu 1,6 kali setiap kalinya. Menjual mengembalikan separuh harga studio terakhir dari jenis itu, alatnya kembali ke pemain, dan studio terakhir tidak bisa dijual. Studio yang sedang dipakai klien tidak bisa dipindah atau dijual.
6. **Garage Booth pertama gratis** dan ditaruh sendiri oleh pemain. Itu langkah baru di tutorial, setelah memilih plot. Sesudah pindah kota berlaku hal yang sama.
7. **Simpanan versi 6:** studio punya id sendiri (`garage_booth`, `garage_booth_2`) dan tempat. Studio dari simpanan lama berdiri di tempat lamanya.
8. **Klien** mengitari bangunan di mana pun letaknya. Karena plot lebih lebar, perjalanan dari stasiun paling lama 20 detik.
9. **Studio meniru tempat rekaman nyata:** garasi bata, bangunan blok rendah di tepi jalan, toko bata di sudut dengan neon, rumah kota putih, dan menara bundar. Dindingnya berperedam. Modul dinding lama (`SM_Wall_*`, `SM_Floor_*`, `SM_AcousticPanel`) dan model lahan (`SM_Parcel_*`) tidak dipakai lagi.
10. **Tanpa kedip:** plot dibangun per bagian dan hanya yang berubah disentuh. Yang baru dirakit di layar semua orang, dari dinding sampai atap; yang dipindah atau dijual tenggelam dulu. Alat yang digeser tetap benda yang sama.
11. **Colokan dan kabel** seperti aslinya. Mengarahkan kursor memunculkan teks melayang: nama, jenis colokan, gunanya, tersambung ke mana, dan cocok atau tidak dengan kabel di tangan. Di HP teksnya muncul saat kabel ditarik.
12. **Aura** di pedestal menurut grade (`config/auras`): Rare satu cincin dan percikan, sampai Mythical dengan lingkaran berputar, berkas cahaya, dan warna yang bergeser. Pemain yang mematikan animasi di Roblox melihatnya diam.
13. **Pemotret:** 3 sampai 10 warga kota datang mendahului band istimewa, berjajar di jalurnya sampai Green Room, ikut ke pintu studio, dan pulang saat musik mulai. Mereka bukan klien dan tidak mengubah peluang band (D13).
14. **Diperiksa tanpa Studio:** aturan tempat, jalur, uang, dan simpanan punya tes sendiri; bangunan, colokan, perakitan, dan aura dijalankan dengan tipe Roblox dari Lune dan digambar dengan `tools/look`.
15. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: menaruh studio dengan mouse dan jari, atap yang menyingkir, animasi perakitan, teks melayang, dan kelancaran di HP. Satu plot dengan kelima studio dan alatnya sekitar 2.000 bagian.

## 2026-12-25 — D55. Revisi 3: ruang tinggi, studio menurut kelas klien, layar yang tenang, toko bergambar

Daftar permintaan pemilik ada di `REVISI_3.md`. Rincian diputuskan sesi utama; pemilik boleh membatalkan. Atas permintaan pemilik, **tidak ada yang dicoba di Studio**.

1. **Plafon:** tinggi dinding ada di `config/plot.studios` (15, 15, 17, 18, 20 stud; dulu semuanya 10). Pintu, papan, tenda, dan peredam ikut naik. Dalam tampilan dekat, dinding yang dilewati kamera memudar, karena sekarang cukup tinggi untuk menghalangi.
2. **Klien dan studio:** seluruh antrean dinilai bersamaan (`clients/Assign.plan`). Urutannya: band istimewa menurut grade, lalu klien lain menurut bayarannya. Yang lebih tinggi memilih lebih dulu, termasuk yang masih berjalan ke Green Room.
   - Server yang memutuskan. Layar pemain hanya mengirim siapa yang diterima, tidak lagi studionya.
   - Band istimewa menahan studio terbaik yang cocok untuknya, juga yang masih dipakai, paling lama 90 detik sejak duduk (`config/bands.holdSeconds`). Tanpa batas itu, studio terbaik akan kosong selama pemain pergi dan resepsionis bekerja sendiri.
   - Pemain tetap boleh menerima klien mana pun selama ada studio kosong yang cocok. Klien yang lebih rendah lalu mendapat studio yang paling sederhana, supaya yang lebih baik tetap tersisa.
   - Kalau studio yang lebih baik kekurangan alat, daftar klien menyebutkannya.
3. **Notifikasi:** bayaran dan reputasi tampil di atas kepala klien yang membayar. Yang dihapus: pesan hasil sesi, pesan "sedang dalam perjalanan", angka yang naik dari dompet, dan pesan sukses untuk hal yang sudah terlihat. Yang tetap: kesalahan, peringatan, band istimewa, simpanan, pindah kota, dan pembelian. Petunjuk paling banyak dua kali.
4. **Reputasi** band besar ada di `config/economy.bigBand` dan `config/bands` (`reputation`), dihitung di `clients/Fame`.
5. **Toko Robux:** harga yang tampil adalah harga yang disebut Roblox kepada pemain itu. Harga di `config/robux` hanya rencana, dan hanya terlihat admin selama id masih 0. Gambar Robux memakai `rbxasset://textures/ui/common/robux@2x.png`; berkas itu ada di keempat versi Roblox di komputer pemilik, tetapi tidak disebut di dokumentasi.
6. **Upgrade alat musik** menunggu desain dari sesi lain.
7. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: tampilan dekat di studio yang tinggi, teks di atas klien, dan jendela toko di HP.

## 2026-12-25 — D56. Kotak Encore: item acak berbayar, mengubah GDD 8 dan D13

Permintaan pemilik: kotak gacha berbentuk kotak alat musik, hanya dengan Robux, berisi alat Legend dan Mythic yang tidak bisa didapat dengan Cash, dipajang bersama patung pemainnya di tempat yang terpisah dari pajangan Cash.

**Ini membalik dua keputusan lama:** GDD 8 ("hindari item berbayar acak") dan D13 butir 2 ("tidak ada pembelian alat langsung dengan Robux"). Yang tetap berlaku dari D13: alat band istimewa hanya untuk Cash, dan tidak ada pembelian yang mengubah peluang band, reputasi, atau Brand Equity.

1. **Isi:** enam kotak, masing-masing satu Legend dan satu Mythic (`config/cases`). Nama dan bentuknya dari desain Figma. **Peluang 80% dan 20%, harga rencana 199 Robux**; keduanya dipilih sesi utama dan boleh diubah pemilik.
2. **Tidak pernah dapat yang sama.** Setelah satu keluar, isi berikutnya dari kotak itu pasti yang lain, dan kartunya menulis 100%. Kotak yang sudah habis tidak bisa dibeli. Jadi pengeluaran terbesar untuk satu kotak adalah dua kali harganya, dan pemain tahu itu sebelum membeli.
3. **Aturan Roblox** (create.roblox.com/docs, `production/monetization/paid-random-items`, dibaca 25 Des 2026):

   | Aturan | Di game |
   |---|---|
   | Semua kemungkinan hasil dan peluangnya dalam persen, sebelum membeli | di setiap kartu, dan di halaman "Look inside" |
   | Peluang diperbarui kalau sebagian sudah dimiliki | `cases/Cases.odds` dipakai untuk kartu dan untuk undiannya |
   | Pemain yang dibatasi tidak boleh membeli | `CaseService` bertanya ke `PolicyService`; sebelum ada jawaban, pembelian ditolak |
   | Setiap pembelian ada gunanya | tidak ada hasil ganda; kalau semuanya sudah dimiliki dan pembelian tetap terjadi, pemain mendapat paket Cash terbesar |

   Jendela pembelian dibuka server, bukan layar pemain. Kuesioner konten game harus menjawab **ya** untuk item acak berbayar.
4. **Panggung Encore** berdiri di kiri halaman depan (dilihat dari jalan), x 97–123, z 0–16. Lahan itu tidak bisa dibangun lagi, juga sebelum panggungnya ada. Mythic di tengah, Legend di kiri dan kanan. Panggung muncul setelah kotak pertama dibuka. Tanda band istimewa dan alas alat Cash tidak berubah.
5. **Hanya pajangan.** Isinya tidak memberi Cash, reputasi, atau kelebihan lain, dan ikut pindah kota.
6. **Model dari Part.** Skrip Blender dari sesi desain disimpan di `art/blender/encore`. `to_parts.py` menerjemahkannya ke `shared/cases/art`. Satu patung dengan alatnya 150–280 Part, auranya 75–190. Aura digambar di layar tiap pemain, hanya dalam jarak 130 stud.
7. **Simpanan versi 7:** `cases` berisi yang dimiliki, yang di panggung, dan jumlah kotak yang dibuka.
8. **Nama** alat (Forgefire, Stormsplit, dan lainnya) adalah nama kerja dari sesi desain dan **belum diperiksa di internet**. Periksa sebelum rilis.
9. **Pohon jalan** di depan plot digeser dari 50 dan 100 ke 92 dan 108 stud dari tengah plot, supaya tidak menutupi panggung.
10. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: animasi membuka kotak, kelancaran dengan tiga aura sekaligus, dan apakah bulu serta kelopak menyala (bola lonjong memakai `SpecialMesh`, dan tampilannya dengan bahan Neon tidak bisa dipastikan tanpa Studio).

## 2026-12-25 — D57. Revisi 4: Encore Hall, teleport, 50 alat, pengali Cash, dan ikon baru

Daftar permintaan pemilik ada di `REVISI_4.md`. Rincian diputuskan sesi utama; pemilik boleh membatalkan. Atas permintaan pemilik, **tidak ada yang dicoba di Studio**.

1. **Uang:** singkatan sampai `Vg` (10^63), lalu "Endless". Simpanan dan alat admin memakai batas yang sama (`Money.MOST`).
2. **Font:** Permanent Marker dibuang. Papan di dunia memakai Montserrat Bold, layar memakai Titillium Web.
3. **Klik kanan** melepas kabel yang dipegang, juga saat sedang diseret. Menyeret dengan klik kanan tetap memutar pandangan.
4. **Ukuran studio:** 36 × 32, 44 × 36, 52 × 40, 60 × 48, dan 72 × 52 stud; tinggi ruang 15, 16, 18, 20, 22. Plot 400 × 176. **Simpanan versi 8** menggeser alat lama: jaraknya dari tengah ruangan tetap, yang menempel di dinding kanan atau belakang tetap menempel.
5. **Bulevar:** jarak antara dua deret plot menjadi 68 stud, dengan dua lajur dan taman di tengah (`config/plot.street`). Pemotret band berdiri mulai dari trotoar, tidak di lajur.
6. **Encore Hall** ada di titik 0, 0 peta (`server/lib/EncoreHall`). Case yang berputar digambar setiap layar sendiri (`client/world/CaseHall`). Aturan item acak berbayar dari D56 tidak berubah: peluang tetap tertulis sebelum membeli, dan jendela pembelian tetap dibuka server. Tanpa id produk, tombolnya bertulisan "Soon".
7. **Teleport:** server hanya mengenal "home", "cases", "store", dan studio milik pemain sendiri. Yang lain ditolak.
8. **Pengali Cash per alat** (`rent` di `config/devices`, dihitung di `clients/Rent`): bayaran × (1 + jumlah `rent` alat yang dimainkan dan terdengar). Alat yang hanya berdiri di ruangan tidak dihitung. Alat lama 2–5%. Klien memilih studio, daftar klien, dan resepsionis ikut menghitungnya.
9. **50 alat Cash** (`config/instruments`, satu-satunya tempat datanya): Club +5%, Stage +10%, Hall +20%, Arena +35%, Headliner +50%, dengan harga dari Figma. Alat yang lebih baik memenuhi semua kebutuhan klien yang dipenuhi alat pertamanya, dengan colokan yang sama dan suara yang lebih baik. Syarat reputasi 40, 150, 400, 700, 1.000 dipilih sesi utama.
   - Nama yang dipakai adalah yang ada di Figma, bukan yang ada di perintah desainnya.
   - Skrip Blender dari sesi desain sudah tidak ada, jadi ke-50 model dibuat ulang dari gambarnya di `art/blender/instruments`: 25–198 Part per alat.
   - **Klien baru:** String Duo (biola dan gitar akustik, reputasi 90) dan Sax Trio (piano, saksofon, bas, reputasi 300). Tanpa mereka, sepuluh alat tidak pernah dimainkan. Sosoknya meminjam model klien lain sampai ada yang sendiri.
10. **Instrument Hall:** gedung 56 × 66 stud di belakang Music Store. Podium dan papannya dari server; alatnya dibangun setiap layar sendiri, hanya dalam jarak 62 stud (`client/world/StoreHall`). Bagian "Drums & Keys" pindah ke sana dan dipecah menjadi Drums & Beats, Keys & Synths, dan Sax & Violin.
11. **Manfaat** tampil di plat besar (`client/ui/Gain`). Aturan: tidak ada teks lain di kartu itu yang lebih besar; dijaga `tests/Client`.
12. **Ikon:** stiker dibuat dari Part dan tampil di `ViewportFrame`, karena mengunggah gambar berarti menerbitkannya di akun pemilik. Di bawah 25 piksel dipakai gambar datarnya. Sumbernya di `art/blender/icons`.
13. **Anggaran Part peta** naik dari 10.500 menjadi 11.500, tanpa alat di Instrument Hall dan case di Encore Hall yang digambar layar masing-masing.
14. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: tepi putih stiker (bahan Neon di `ViewportFrame` tidak bisa dipastikan tanpa Studio), kelancaran di Instrument Hall dan HUD pada HP, naik kereta ke ketiga tempat, dan jarak berjalan di plot yang lebih besar.

## 2026-12-25 — D58. Gaya peta: kota dari alat studio

Sumber: halaman "Gaya Peta" di Figma, dibuat pemilik. Desain itu digambar di atas jalan lama (satu jalan, 24 stud). Sejak D57 jalannya bulevar dengan taman di tengah, jadi kitnya dipasang ke tata letak yang sekarang. Letak plot, lebar jalan, jalur klien, dan letak pohon jalan tidak berubah. Rincian diputuskan sesi utama; pemilik boleh membatalkan. **Tidak ada yang dicoba di Studio.**

1. **Warna polos.** Rumput, trotoar, aspal, pohon, taman, dan perabot memakai SmoothPlastic dari satu palet (`config/town`). Neon hanya untuk lampu dan tepi plot terpilih. Warna colokan tidak dipakai di jalan; dijaga `tests/Town`.
2. **Tidak ada Terrain lagi.** Rumput adalah jalur dua warna selebar 7 stud yang bersebelahan, bukan bertumpuk, supaya tidak berkedip (`server/lib/Turf`). Rumput di bawah plot sekarang milik kota, jadi tidak dibangun ulang saat plot diambil. Bukit adalah lima silinder bertingkat. Tanah di luar pagar ada dalam satu model yang tidak ikut streaming, supaya cakrawala tidak berlubang.
3. **Kit jalan** ada di `server/lib/Props`: tuts penyeberangan, tanda level, tiga ubin khusus, lampu tiang mic, bangku flight case, pot drum, pagar tanaman ekualiser, pagar fader, taman piringan hitam, papan plot, dan bukit. Tiga pohonnya ada di `server/lib/Trees`.
4. **Penyesuaian ke bulevar:** satu oktaf di setiap lajur (10 stud, bukan 14), dan meter di tiap lajur membesar ke arah jalannya. Tepi taman tengah memakai tepi yang sama dengan trotoar.
5. **Tepi plot terpilih** (`client/world/PlotEdge`): lima ruas krem, dua amber, satu tomat, berulang mengelilingi plot dan menyala bergiliran. Pemain yang mematikan animasi melihat semuanya menyala.
6. **Taman tema di plot kosong (D53) tetap ada**, dengan warna baru. Taman piringan hitam ditaruh di kiri dan kanannya. Plot pemain mendapat tiga, berlabel warna kota, yang hilang kalau ada studio atau jalan di situ.
7. **Tiang gerbang** plot mengikuti gambar desain: arang dan krem, dengan blok warna kota. VIP tetap emas.
8. **Font papan plot tetap Montserrat**, bukan Permanent Marker seperti di gambar, karena pemilik meminta font tulisan tangan dibuang (D57).
9. **Yang tetap**, sesuai desain: gedung latar, pagar paranada, terowongan, Green Room, lobi, dan bentuk studio. Encore Hall dan bangunan Music Store tidak ada di desain, jadi tidak diubah; halaman tokonya ikut warna trotoar.
10. **Jumlah Part peta** naik dari 11.226 menjadi 16.053. Yang membayang turun dari 6.753 menjadi 6.623, dan yang bertekstur dari 6.918 menjadi 976. Batas di `tests/Map` menjadi 16.500 Part dan 6.800 bayangan. Kalau berat di HP, kurangi dulu sambungan trotoar dan ubin khusus (`seam` dan `tile` di `config/town`), seperti saran desainnya.
11. **Belum dibuat:** tuts yang berbunyi saat diinjak. Desain menyebutnya ide lanjutan.
12. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: kelancaran, warna rumput di keempat kota, dan kedipan di tepi jalur dari jauh.

## 2026-12-25 — D59. Revisi 5: HUD, kasir, cahaya, bonus reputasi case, dan pendapatan per detik

Daftar permintaan pemilik ada di `REVISI_5.md`. Rincian diputuskan sesi utama; pemilik boleh membatalkan. **Tidak ada yang dicoba di Studio.**

1. **HUD:** kartu klien dan jarum sinyal dihapus (`ui/SignalMeter` dibuang). Angka sinyal dan sasarannya pindah ke banner klien, karena pemain masih perlu tahu apakah lagu boleh dimulai.
2. **Kolom kiri** (`HudView.leftKeys`) memakai tombol yang sama dengan kolom kanan. Di HP tombolnya memendek supaya jempol kiri tetap punya tempat.
3. **Kasir** (`config/store.cashier`): meja kasir lama di samping pintu. Prompt-nya membuka panel toko dengan tab "Everything". Gambar barang hanya dibuat untuk yang terlihat di layar, karena daftarnya panjang. Server tetap memeriksa bahwa pembeli ada di toko.
4. **Cahaya studio:** lampu di kedua sisi plafon, jangkauan 42–60 stud, dan warna bayangan yang lebih terang di tiga kota. `tests/Map` menghitung cahaya di seluruh lantai dan menolak sudut yang gelap.
5. **Isi case menambah reputasi. Ini mengubah D13, D51, dan D56 poin 5** atas permintaan pemilik.
   - Legend +5%, Mythic +15% per item. Semua dua belas item: +120%. Angkanya di `config/cases` (`reputation`).
   - Dihitung selama item dimiliki, tidak harus di panggung, dan hanya untuk sesi yang menambah reputasi.
   - Yang tetap: tidak ada Cash, Brand Equity, atau pengaruh ke jadwal band istimewa. Peluang tetap tertulis sebelum membeli.
   - Akibatnya, pemain yang membayar lebih cepat membuka klien, alat, dan pindah kota yang bersyarat reputasi. Kalau terasa tidak adil saat playtest, turunkan angkanya.
6. **Nama alat** (`Gear`): tidak lagi tembus dinding, terbaca sampai 26 stud. Tampilan Wire membacanya dari jauh (`client/world/GearTags`).
7. **Pendapatan per detik** (`clients/Income`): rata-rata bayaran semua klien yang bisa main dengan alat di studio itu, dibagi waktu dari satu klien ke klien berikutnya. Yang dihitung: alat, level studio, gaya, kota, pass, boost, dan jumlah studio yang berbagi klien.
   - Dipilih rata-rata, bukan klien termahal: di `tools/pace` dengan staf, papan menunjukkan 0,8–1 kali pendapatan sebenarnya, sedangkan dengan klien termahal sampai 2,8 kali.
   - Angka ini berlaku kalau studionya terus terisi. Papan menjanjikan terlalu banyak kalau tidak ada yang sempat mengisi studio: 2,8 kali tanpa staf di menit 60, dan 2,3 kali dengan empat Pro Studio tambahan.
8. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: terang di dalam kelima studio, letak kolom kiri di HP, dan kelancaran tab "Everything".

## 2026-12-25 — D60. Lima gedung studio baru: alat studio raksasa

Sumber: halaman "Gedung Studio" di Figma, permintaan pemilik lewat sesi desain, karena gedung lama terlihat seperti bawaan Roblox. Dikerjakan di cabang `m3-gedung-studio` dari `m3-prestige`. **Tidak ada yang dicoba di Studio.**

1. **Bentuk luar:** Garage Booth = ampli gitar, Practice Room = metronom di atas tuts piano, Band Room = badan drum dengan satu set drum di atap, Recording Studio = mesin pita, Pro Studio = meja mixer dengan mic raksasa.
2. **Kode:** bentuk luar ada di `server/lib/Houses`, isi ruangan tetap di `server/lib/Shells`. Ke-701 Part sudah dibandingkan satu per satu dengan model dari sesi desain: letak, ukuran, arah, warna, dan bahannya sama. Dua perbedaan yang disengaja: pipi kayu mesin pita digeser 0,02 stud supaya tidak berkedip dengan plafon, dan Band Room punya satu Part tembus pandang untuk tulisannya.
3. **Yang tetap:** isi ruangan, plafon dan lampu D59, ruang kontrol, luas, tinggi ruang, pintu, dan tempat papan gaya.
4. **Nama studio** tertulis di gedungnya, dengan nomornya kalau ada lebih dari satu ("GARAGE BOOTH 2"). Tulisan nama yang melayang di atas atap (D59) dihapus.
5. **Pendapatan per detik** pindah dari atas atap ke bagian atas pintu, tepat di bawah papan gaya, karena benda di atap menutupinya. Tulisannya tidak tembus gedung dan tidak pernah lebih kecil dari ukuran yang bisa dibaca. Dari belakang gedung tidak terlihat.
6. **Batas Part satu plot** di `tests/Map` naik dari 2.750 menjadi 2.850. Kelima studio bersama isinya: 1.168 Part, tadinya 1.079. Yang membayang 705, tadinya 594. Batas satu studio tetap 300; Pro Studio sekarang 297, jadi hampir tidak ada ruang untuk tambahan.
7. **Dijaga tes** (`tests/Houses`): hanya warna kota, tidak ada dua warna di satu bidang, tidak menyentuh tetangga, pintu dan papan gaya bebas, dan namanya tertulis.
8. **Belum dibuat:** gerakan (bandul, gulungan pita, lampu level, simbal). Di Figma itu masih usulan.
9. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: tulisan nama di kelima gedung, tulisan pendapatan di pintu, dan kelancaran dengan banyak studio.

## 2026-12-25 — D61. Lampu studio tidak lagi menyilaukan dari luar

Pemilik melihatnya di Studio: muka gedung putih menyala dan sakit di mata. Mengubah D59 poin 4 dan D60 poin 2.

1. **Sebab utama:** lampu plafon dari D59 menjangkau 42 sampai 60 stud dan cahayanya tembus dinding, jadi muka gedung mendapat cahaya itu di atas cahaya matahari. Tes waktu itu hanya menghitung batas gelap di dalam, bukan cahaya di luar.
2. **Lampu plafon mati**, dan setiap layar hanya menyalakan lampu studio yang sedang dimasuki pemainnya atau dilihatnya di tampilan Wire (`client/world/RoomLight`). Terang datang dan pergi perlahan. Dari jalan, bagian dalam studio jadi lebih redup.
3. **Di dalam** kekuatan lampu turun sekitar sepertiga, tetap di kedua sisi plafon.
4. **Bahan Neon di muka gedung** tinggal lampu kecil kuning atau merah. Lubang udara Band Room, dua meter Recording Studio, serta lampu level dan strip samping Pro Studio memakai warna yang sama tanpa menyala. Ini berbeda dari Figma.
5. **Pendar layar (`BloomEffect`)** diatur di `Scenery`: Intensity 0,2 dan Size 12. Berlaku untuk seluruh kota.
6. **Dijaga tes:** `tests/RoomLight` (lampu mati saat tidak ada orang; di dalam rata, tidak gelap dan tidak silau) dan `tests/Houses` (tidak ada Neon besar di muka gedung).
7. **Belum diuji di Studio.** Hitungan cahayanya perkiraan: berkurang lurus dengan jarak.

## 2026-12-25 — D62. Terang di dalam studio secukupnya

Pemilik melihatnya di Studio setelah D61: bagian dalam silau, dan saat masuk rasanya seperti kecerahan layar tiba-tiba dinaikkan. Mengubah D61 poin 3.

1. **Kekuatan lampu** satu ruangan turun dari 2,8 menjadi 1,1. Di tengah ruangan cahaya lampunya sekitar 0,45. Sebelum Revisi 5 angkanya sekitar 0,5 dan tidak pernah dikeluhkan silau. Bedanya dengan dulu: sudut ruangan sekarang juga dapat cahaya (0,29 ke atas, dulu 0).
2. **Tidak melonjak:** lampu datang dalam sekitar dua detik, tadinya setengah detik.
3. **Saat atap disingkirkan** supaya kamera bisa melihat ke dalam, lampu hanya setengah, dan atap tetap diberi bayangan supaya matahari tidak ikut masuk. Dokumentasi Roblox tidak menyebut apakah Part yang tidak terlihat tetap membayangi, jadi bagian ini harus dilihat di Studio.
4. **Strip lampu Neon** di plafon dan dinding lebih gelap: `#D6B98A`, tadinya `#FFE3B0`.
5. **Dijaga tes** (`tests/RoomLight`): batas bawah dan batas atas terang, waktu lampu datang, dan terang strip.
6. **Yang tetap:** warna bayangan kota dari D59. Kalau masih terlalu terang, turunkan `LIGHT` di `server/lib/Shells` dulu, baru `ambient` di `config/cities`.

## 2026-12-25 — D63. Inventory, beli beberapa, dan tombol atap (Revisi 6)

Permintaan pemilik: menata ruangan masih sangat repot. Rancangan di `REVISI_6.md`. Cabang `m3-gedung-studio`. **Tidak ada yang dicoba di Studio.**

1. **Inventory** (`InventoryController`, `ui/InventoryView`) menggantikan daftar "Your gear". Rak di bawah layar, ruangan tetap terlihat. Bagiannya ada di `config/gearSections` dan mengikuti bagian Music Store: All, Instruments, Mics, Mixers & Amps, Speakers, Power, Decor, dan In room. Barang yang sama ditumpuk.
2. **Menaruh beberapa:** setelah satu ditaruh, salinan berikutnya langsung di tangan, di samping yang tadi dan dengan arah yang sama. Cancel kembali ke rak.
3. **Place all** (`Actions.placeAll`, `studio/Arrange`) menaruh semua isi tab yang terbuka, paling banyak 60 sekaligus (`economy.placeMost`). Jarak antar alat 2,2 stud selama muat, supaya pemain band bisa berdiri dan berjalan. Mixer dan speaker masuk ruang kontrol kalau ada. Yang sudah terpasang tidak digeser. Kabel tetap dipasang pemain: itu inti permainannya, dan pemasang otomatis dijual sebagai pass dan staf.
4. **Beli beberapa:** 1 sampai 20 sekaligus (`economy.buyMost`). Tiap salinan tetap lebih mahal dari yang sebelumnya, jadi harganya sama dengan membeli satu per satu. Semua atau tidak sama sekali. Kabel premium tetap sekali beli. Uang untuk alat klien pertama tetap dijaga, juga kalau pemain meminta tiga mikrofon.
5. **Atap:** tombol "Roof on / Roof off" di samping Wire. Berlaku untuk semua studio milik pemain, **hanya di layarnya sendiri**, dan tersimpan (`Schema` versi 9, `roof`). Dipilih di layar sendiri supaya gedung alat raksasa di kota tetap utuh bagi pemain lain. Nama studio di empat gedung ada di bagian atap, jadi ikut hilang.
6. **Kesalahan lama yang ditemukan:** atap yang disingkirkan masih menangkap ketukan (`CanQuery`), jadi mengetuk alat di tampilan Wire untuk memindahkannya kemungkinan tidak berfungsi sejak D54. Sudah diperbaiki.
7. **Tutorial** menunjuk "Place all" di rak, dan "Close this list" menunjuk tombol tutup rak.
8. **Belum diuji:** semuanya di Studio dan di HP. Paling perlu dilihat: rak di HP dengan ruangan di atasnya, urutan menaruh beberapa barang dengan jari, dan hasil Place all di kelima studio.

## 2026-12-25 — D64. Animasi buka kotak Encore dari Blender

Permintaan pemilik: satu animasi untuk setiap kotak yang dibuka, se-epik dan se-eksklusif mungkin, dibuat di Blender dari aset yang sudah ada. Rincian diputuskan sesi animasi; pemilik boleh membatalkan. Nomor D58 sampai D63 dipakai sesi utama (`m3-prestige` dan `m3-gedung-studio`).

1. **Dua belas film, bukan enam.** Satu kotak bisa memberi Legend atau Mythic, dan keduanya perlu akhir sendiri. Lima detik pertama sama untuk kedua hasil, supaya hasilnya tidak bisa ditebak dari awal.
2. **Gembok dua warna jadi penentu** di semua kotak: cahaya berpindah antara oranye (Legend) dan anggur (Mythic), lalu satu sisi menang. Mythic selalu terlihat seperti Legend dulu.
3. **Tempatnya Encore Stage**, karena di situlah isinya dipajang di game. Semua kotak, alat, pemain, aura, dan panggung adalah model dari `art/blender/encore`; unsur raksasa di belakang panggung memakai bentuk yang sama dalam ukuran besar.
4. **Panjang:** Legend 13 detik, Mythic 13,5 detik.
5. **Tanpa tulisan nama alat** di gambar. Nama alat masih nama kerja (D56), dan game menulisnya sendiri.
6. **Batas kilatan cahaya:** paling banyak tiga per detik di lebih dari seperempat layar (ITU-R BT.1702), karena pemainnya anak-anak. Diukur `check.py` di setiap frame, dan batas ini juga berlaku untuk perubahan berikutnya.
7. **Suara** disintesis dari nol (`sound.py`). Belum ada yang mendengarnya selain lewat pengukuran.
8. **Belum dipasang di game.** Mengunggah video ke Roblox berbayar 2.000 Robux per berkas dan hanya bisa dilakukan pemilik, jadi semua film juga ada dalam satu berkas gabungan. Selama belum diunggah, game tetap memakai animasi lama di `client/ui/CaseView`.

## 2026-12-25 — D65. Film buka kotak di dalam game (Revisi 7)

Permintaan pemilik: terapkan animasi buka kotak (D64) ke dalam game. Rancangan di `REVISI_7.md`. Cabang `case-openings`, di atas `m3-gedung-studio`. **Tidak ada yang dicoba di Studio**, dan pemutarnya memang belum bisa dicoba sebelum videonya diunggah.

1. **Satu video, dua belas film** (`config/caseFilms`, `cases/Films`). Isi kotak tetap ditentukan server; layar pemain hanya memilih film yang sesuai dan melompat ke sana dengan `TimePosition`.
2. **Selama `id` masih 0, tidak ada yang berubah.** Kotak terbuka dengan animasi lama. Mengunggah videonya berharga 2.000 Robux dan hanya bisa dilakukan pemilik (`PANDUAN_ROBUX.md` bagian 7).
3. **Tidak ada bocoran:** layar hitam dan tanpa suara sampai posisi video benar-benar berada di dalam film yang tepat, dan video dihentikan sebelum film berikutnya. Kalau komputer pemain macet dan video kebablasan, layarnya ditutup hitam.
4. **Pemain yang sudah membayar selalu melihat isinya.** Kalau video tidak termuat dalam 4 detik, tidak bergerak, atau macet di tengah, animasi lama atau alatnya langsung yang tampil. Dokumentasi Roblox tidak menjelaskan berapa lama lompatan berlangsung, atau apakah video dimuat selagi tidak terlihat; pemutarnya dibuat tahan terhadap keduanya, dan semuanya diuji dengan `VideoFrame` tiruan.
5. **Hanya tombol Skip yang melewatkan film.** Di animasi lama ketukan di mana saja mempercepatnya; film yang dibayar tidak boleh hilang karena tersentuh.
6. **Menunggu jendela Roblox hilang** (`PromptProductPurchaseFinished`), paling lama 6 detik: jendela "berhasil" milik Roblox menutupi segalanya. Dokumentasinya tidak mengatakan apakah peristiwa itu sampai ke sisi pemain, jadi ada batas waktunya. Ini juga berlaku untuk animasi lama.
7. **Memori:** video dimuat sejak tab Cases terbuka, dan dilepas 30 detik setelah pemain berhenti melihat kotak.
8. Pemain dengan pengaturan "kurangi gerakan" mendapat animasi lama.
9. **Belum diuji:** semuanya di Studio dan di HP. Yang paling tidak pasti: berapa lama lompatan ke film yang jauh di belakang (Eclipse, detik 154), dan suaranya di HP.

## 2026-12-26 — D66. Karpet di lantai kelima studio

Sumber: halaman "Gedung Studio" di Figma, bagian 6, permintaan pemilik lewat sesi desain. Cabang `m3-gedung-studio`. **Tidak ada yang dicoba di Studio.**

1. **Bentuk** (`server/lib/Carpets`): Garage Booth = kain speaker dengan lis merah di atas beton, Practice Room = ubin karpet dengan empat pad, Band Room = kulit drum, Recording Studio = dua gulungan pita, Pro Studio = kanal mixer dengan tutup fader. Ke-75 Part sudah dibandingkan satu per satu dengan desain: letak, ukuran, warna, dan bahannya sama.
2. **`StudioFloor` tetap di tempatnya, tetapi tidak terlihat.** Papan di Figma menyuruh menurunkannya, dan itu keliru: kabel, alat, dan kamera Wire diukur dari permukaannya, dan pemain berdiri di atasnya. Lapisan karpet paling atas tepat setinggi lantai lama.
3. **Karpet hanya untuk dilihat:** tidak menahan orang, tidak menangkap ketukan, tidak membayangi. Foldernya sendiri ("Carpet"), jadi tidak ikut hilang bersama atap atau dinding. Pada studio baru, karpet muncul bersama lantainya (`Assembly`).
4. **Dihapus:** keset di pintu dan warna lantai ruang kontrol. Dinding ruang kontrol sekarang turun sampai tanah, karena karpet berhenti di sampingnya.
5. **Dua batas Part di `tests/Map` naik.** Satu studio: 300 menjadi 320, karena Pro Studio sekarang 313. Satu plot penuh: 2.850 menjadi 2.900, karena sekarang 2.872 (tadinya 2.816). Karpet tidak membayangi, jadi bebannya lebih ringan daripada Part biasa.
6. **Lampu** Band Room dan Recording Studio turun 10 persen, Pro Studio sekitar 12 persen. Lantainya sekarang lebih muda dari kayu, dan pemilik sudah dua kali mengeluhkan silau (D61, D62). Garage Booth dan Practice Room tidak diubah.
7. **Dijaga tes** (`tests/Carpets`). Tiap aturan sudah dicoba dirusak satu per satu, dan tes yang tepat menangkapnya.
8. **Belum diuji:** semuanya di Studio dan di HP. Paling tidak pasti: seperti apa tekstur Carpet milik Roblox dalam warna-warna ini, dan apakah lantai muda terasa silau, terutama saat atap disingkirkan.

## 2026-12-26 — D67. Animasi buka kotak langsung sebagai 3D di game (Revisi 8)

Pemilik: "saya mau animasi gacha tersebut sudah berasal dari blender yang diterapkan langsung di roblox studio. jadi bukan dalam bentuk video". Menggantikan D65 dan D64 poin 8. Rancangan di `REVISI_8.md`. Cabang `case-openings`. **Tidak ada yang dicoba di Studio**; gambarnya diperiksa tanpa Studio, di samping film aslinya.

1. **Skrip adegan yang sama, hasil yang lain.** Skrip film D64 dijalankan lagi di Blender, dan setiap bentuk juga mencatat Part Roblox penyusunnya. Yang ditulis untuk game: Part, gerak, kamera, lampu, warna, dan cahaya, sebagai keyframe seperlunya (`cases/scenes`, 19 berkas, 1,9 MB). Tidak ada yang digambar ulang dengan tangan.
2. **Tanpa unggahan dan tanpa biaya.** Modelnya Part biasa seperti di Encore Hall; cahaya lembutnya memakai gambar bawaan Roblox. Pilihan lain, yaitu mengimpor mesh dari Blender, tampil lebih halus, tetapi pemilik harus mengunggah ratusan mesh dengan tangan.
3. **Pemutar video dihapus**, bersama unggahan 2.000 Robux di `PANDUAN_ROBUX.md`. Filmnya tetap ada sebagai acuan dan bahan promosi.
4. **Main di layar pemain** (`client/world/CaseScene`): panggung dibangun 3.000 stud di atas kota selagi jendela Roblox masih terbuka, sedikit di setiap frame. Selama adegan berjalan kamera, cahaya, dan layar lain dipinjam, lalu dikembalikan persis seperti semula. Server tidak berubah.
5. **Tanpa bocoran:** bagian sebelum gembok memilih ada di satu berkas per kotak, dipakai bersama Legend dan Mythic. Tes membandingkan kedua panggungnya Part demi Part sampai saat itu.
6. **Gambar terakhir tetap hidup** di belakang kata-kata: confetti, aura, dan penonton terus bergerak. **Skip** melompat ke gambar terakhir itu, bukan lagi ke gambar diam.
7. **Animasi lama tetap ada** untuk pemain dengan "kurangi gerakan", dan kalau panggungnya gagal atau belum jadi dalam 12 detik.
8. **Lampu disetarakan dengan film** di dua belas titik panggung, dengan anggapan D61 bahwa cahaya Roblox berkurang lurus dengan jarak. Kalau di Studio terlalu gelap atau terang, ubah `lamp` dan `ambient` di `config/caseScenes`.
9. **Batas kilatan** D64 poin 6 diukur lagi untuk versi ini: paling banyak 2 per detik (batas 3), juga untuk merah saja.
10. **Suara:** trek lengkap dari filmnya (rata-rata 154 bunyi per adegan), diunggah gratis ke akun pemilik pada 26 Des 2026 dengan nomor aset 115458819245802. Mulainya mengikuti posisi gambar. Selama trek belum selesai dimuat, atau kalau tidak pernah datang, setiap hentakan memakai suara bawaan Roblox. Versi pertama hanya punya hentakan itu (rata-rata 18 per adegan), dan pemilik menilainya sangat minim.
11. **Beban:** 860 sampai 1.540 Part terlihat bersamaan, tergantung adegannya. Di komputer ini satu frame butuh rata-rata 2 sampai 7 ms di luar Roblox. Di HP belum diukur.
12. **Kesalahan lama yang ikut diperbaiki:** di sudut pandang orang pertama kursor tetap terkunci selama kotak dibuka, jadi tombolnya tidak bisa ditekan. Berlaku juga untuk animasi lama.
13. **Belum diuji:** semuanya di Studio dan di HP, terutama terang gelapnya, kelancarannya, dan suaranya.

## 2026-12-26 — D68. Trading antar pemain (M5, melaksanakan D13)

Pemilik: "lanjutkan sistem trade antar player yang sudah disepakati". Kesepakatannya D13, GDD 16.3, dan ROADMAP M5. Rancangan di `PLAN_M5_TRADING.md`. Cabang `m5-trading`. **Belum dicoba di Studio.**

1. **Yang bisa ditukar:** alat band istimewa dengan alat, atau dengan Cash. Isi kotak Encore tidak, karena D13 hanya menyebut alat band dan isi kotak berasal dari item acak berbayar.
2. **Kedua sisi harus memberi sesuatu**, paling banyak 4 alat ditambah Cash, dan Cash hanya untuk membayar alat. Hadiah satu arah tidak ada: "kasih dulu, nanti kubayar" adalah penipuan yang paling umum.
3. **Batas** (`config/trade`): bermain satu jam dulu, 10 trade per hari, Cash paling banyak 2 kali nilai katalog alatnya, dan 5 juta Cash masuk per hari. Cash dihitung menurut kemajuan **penerimanya** (`economy/Scale`), supaya pemain lama tidak bisa membawa pemain baru ke studio terakhir. Semuanya angka awal.
4. **Transfernya tiga langkah** (`trade/Swap`, `lib/TradeBook`, `TradeService`): barang ditahan di kedua simpanan, kedua simpanan dipastikan ada di DataStore, lalu satu tulisan ke `Trades_v1` memutuskan jadi atau batal. Simpanan dua pemain adalah dua kunci, jadi tidak ada cara menulis keduanya sekaligus. Siapa pun yang memuat simpanan dengan barang tertahan bertanya ke catatan itu.
5. **Yang dites:** pemain keluar, server mati, DataStore gagal, dan jawaban hilang, di atas ProfileStore asli, termasuk 60 dunia dengan gangguan acak. Setelah **setiap** tulisan ke DataStore, setiap nomor seri harus ada tepat satu dan jumlah Cash harus tetap. Delapan kerusakan yang disengaja: tujuh tertangkap, satu ternyata tidak mengubah apa pun.
6. **Roblox:** `PolicyService` `IsPaidItemTradingAllowed` ditanyakan per pemain (docs PolicyService dan Community Standards "Paid Item Trading", dibaca 26 Des 2026). Sebelum ada jawaban, trade ditolak. Pemain lain hanya melihat "Can't trade right now", bukan alasannya. `CaseService` memakai pertanyaan yang sama (`lib/Policy`).
7. **Harga khusus alat pertama sekarang sekali seumur simpanan** (`collection.started`). Sebelumnya syaratnya "tidak punya alat", dan itu bisa diulang dengan menukarkan alatnya.
8. **Tidak bisa pindah kota selama trade sedang disimpan**, supaya Cash bernilai kota lama tidak terbawa.
9. **Alat dari menu Admin ditandai** (`bound`) dan tidak bisa ditukar di game yang terbit, karena nomornya bukan dari `SerialBook`. Di Studio boleh. Alat admin di simpanan lama belum bertanda; game belum terbit, jadi itu hanya mungkin pada akun pemilik.
10. **Trading Post** di taman tengah (`config/plot` `street.post`, x 62): meja DJ raksasa dengan piringan sisi A dan B, dan crossfader di antaranya. Ada di daftar Teleport. Daftar pemain juga terbuka dari tombol **Trade** di jendela koleksi, jadi tidak ada tombol baru di HUD.
11. **Simpanan versi 10.** Server lama menolak simpanan yang sudah versi 10, seperti biasa.
12. **Belum dikerjakan:** leaderboard koleksi (GDD 16.4), trade antar server.
13. **Belum diuji:** semuanya di Studio, dengan dua pemain sungguhan, dan di HP. Paling perlu dicoba: berapa lama "Handing it over" pada DataStore sungguhan, dan apakah kartu undangannya mengganggu saat pemain sedang memasang kabel.

## 2026-12-27 — D69. Audit dari sisi pemain, lalu Revisi 9

Pemilik: "jadilah auditor dari pov player nantinya", lalu "lakukan revisi pada bagian yang belum sempurna ... (saya mengikuti saranmu) ... jangan lakukan perubahan yang menyebabkan kerusakan". Temuannya di `AUDIT_PEMAIN.md`, rancangan dan hasilnya di `REVISI_9.md`. Cabang `revisi-9`, dari `m5-trading`. Kali ini **semuanya dicoba di Studio**, di PC, di layar HP tiruan, dan dengan dua pemain.

1. **Server tidak lagi mengukur jarak pemain ke colokan.** Aturan 40 stud itu sisa plot kecil di M1 dan menolak kabel pertama setiap pemain baru, tanpa pesan. Yang tetap dicek: studionya milik pemain itu, colokannya ada, dan aturan kabel.
2. **Satu daftar "apa yang kurang di ruang ini"** (`studio/Needs`): alat termurah dari Music Store yang membuat klien tujuan ruang itu bisa bermain. Dipakai HUD, toko, daftar klien, menu Admin, dan simulator, jadi tidak bisa saling bertentangan. Practice Room sekarang terisi dengan 486 Cash; sebelumnya pemain diarahkan ke mixer 4 kanal dan ampli yang tidak perlu (901 Cash).
3. **Satu tombol untuk satu putaran** (`clients/Desk`): kotak di atas layar bergantian menawarkan Accept, Start session, atau Go there, juga untuk studio lain. Sesi boleh diminta mulai selagi klien masih berjalan masuk (`eager`). Setiap klien tetap butuh ketukan pemain, jadi game tidak main sendiri (GDD 7.4), dan pekerjaan resepsionis tetap berguna. Di tutorial jalurnya tetap lewat daftar.
4. **Angka yang berubah:** teknisi 9.000 menjadi 2.500 Cash, resepsionis 15.000 menjadi 4.000, quest mulai dari studio pertama dengan target lebih pendek (12 sesi, 600 Cash, 8 sesi bagus, 6 klien sejenis), dan alat bisa dijual separuh harga (`economy.gearBack`). Simulator, menit pertama kali: Practice Room 9,3 menjadi 8,4; terisi 18,2 menjadi 11,1; teknisi 53 menjadi 19; Band Room 34 menjadi 35; Recording Studio 72 menjadi 68; Pro Studio 114 menjadi 107; kota pertama 124 menjadi 117. Yang memendek adalah awalnya, tempat pemain paling mudah pergi.
5. **Masih ada dua jeda panjang:** Band Room terisi 10 menit setelah dibangun, Recording Studio 13 menit. Tidak diubah tanpa hasil playtest; sekarang setidaknya HUD menghitung alatnya satu per satu.
6. **Satu jendela pada satu waktu** (`ui/Windows`). Jendela baru harus mendaftar di sana. Meja trade menutup yang lain, tetapi tidak bisa ditutup oleh yang lain.
7. **Gambar yang tetap ada dipindahkan, tidak dibuat ulang** (`ui/Pictures`): `ViewportFrame` baru kosong sekejap.
8. **Kabel Premium langsung menggantikan semua yang biasa** saat dibeli. Tidak ada alasan memilih yang lebih buruk.
9. **Di HP, tampilan Wire memperlihatkan dua colokan kabel berikutnya**, bukan seluruh ruangan, selama ada klien. Mencubit keluar memperlihatkan semuanya dan tetap begitu. Dengan teknisi atau Auto-Patch tampilannya selalu utuh, supaya layar tidak meloncat-loncat.
10. **Not musik saat sesi, tanpa cahaya apa pun** (`world/Show`), karena pemilik dua kali mengeluhkan silau (D61, D62).
11. **Garage Duo dan Podcast Duo sekarang dua orang.** `several` di `config/archetypes` membolehkan lebih dari satu duo sekaligus; tanpa itu jumlah kliennya akan turun.
12. **`Enum.Material.Glass` tidak dipakai di Music Store:** Roblox tidak menggambar tulisan di belakangnya.
13. **Belum dikerjakan, dan sengaja:** musik dan suara (B1; perlu unggahan ke akun pemilik, dan sesi lain sedang membuatnya) beserta pengaturannya (C14), isi baru per kota (E1), klien langganan, papan peringkat, dan lencana (E2).
14. **Belum diuji:** HP sungguhan, simpan dan muat (API Studio mati), Robux, dan lebih dari dua pemain.

## 2026-12-27 — D70. Suara untuk seluruh game

Pemilik: suara buka kotak kurang bagus dan kurang besar, dan bangun, transaksi, dan lainnya tidak bersuara sama sekali.

1. **Asal suara:** Stable Audio 3 Small SFX, dijalankan di laptop pemilik (`D:/stable-audio`, tidak masuk git). Pemilik memilihnya, menyetujui syaratnya, dan memilih sendiri setiap suara dari tiga contoh (`art/sound/picks.json`).
2. **30 suara di satu berkas** (nomor aset 128722599665972, 50 detik), letaknya di `config/soundSheet`, kerasnya di `config/sounds`. Satu nomor, jadi satu kali memuat. `PlaybackRegion` tidak dipakai karena dokumentasi Roblox tidak menjelaskan perilakunya.
3. **Tidak ada remote baru.** `SoundController` mendengarkan kabar yang sudah dikirim server; `sound/Cues` (murni, dites) menentukan suaranya. Suara gedung, alat, dan bayaran klien datang dari tempatnya di dunia.
4. **Yang ditolak hanya berbunyi sekali,** lewat pesannya di HUD.
5. **Trek buka kotak versi 2** (nomor aset 96885334020641): dentuman, gembok, hembusan, kaca, api, petir, dan penonton diganti; melodi tetap. -9,8 LUFS (sebelumnya -12,4), dan volumenya di game 1 (sebelumnya 0,6).
6. **Lisensi:** Stability AI Community License. Untuk pemakaian komersial pemilik perlu mendaftar di stability.ai/license sebelum game terbit. "Powered by Stability AI" ditulis di deskripsi game; lisensinya tidak jelas untuk game yang hanya memakai hasil suaranya.
7. **Diuji di Studio 27 Des 2026** (`tools/studio/play.py`, mencatat `PlaybackLoudness` setiap suara): membangun, membeli, kabel, klien, sesi, bayaran, teleport, dan buka kotak berbunyi. Empat cacat ditemukan dan diperbaiki:
   - Roblox menelan 10 sampai 20 ms pertama kalau pemutar yang sama melompat lagi, jadi klik kedua dan seterusnya hilang. `Sfx` mulai 0,03 detik lebih awal, di bagian senyap.
   - Gedung naik tanpa suara, karena kamera saat membangun lebih jauh dari batas dengar. Suara di dunia kini mengikuti jarak pemain kalau itu lebih dekat.
   - Bayaran klien hilang di studio yang jauh, karena plot 400 studs lebarnya. Yang milik pemain sendiri tidak pernah terdengar lebih jauh dari 30 studs; milik tetangga tetap memudar.
   - Kotak yang dibuka dari tampilan kabel hanya memperlihatkan kabelnya: `WireCamera` menimpa kamera animasi. Kini ia diam selama animasi (`Modes.scene`).
8. **Tombol kecil dan tipis (permintaan pemilik, 27 Des 2026):** bunyi tombol seperti Inventory terlalu besar. Klik turun 15,6 dB dan diputar 1,8 kali lebih cepat, jadi lebih tinggi dan tipis. Semua suara lain ikut turun 6 sampai 12 dB (`volume` 0,8 jadi 0,4, ditambah per suara), kecuali trek buka kotak. Tes menjaga klik tetap yang paling pelan.
9. **Belum diuji:** HP, trading antar dua pemain, menjual, dan bunyi pembelian Robux. Claude tidak bisa mendengar; enak atau tidaknya dinilai pemilik.

## 2026-12-27 — D71. Klien langganan, isi khas tiap kota, pencapaian, dan papan peringkat (Revisi 10)

Pemilik: "kerjakan yang belum dikerjakan, lakukan sembari sesi lain sedang berjalan. usahakan tidak bertabrakan". Rancangan di `REVISI_10.md`, cabang `revisi-10`, dari `game-sounds`. Suara tetap milik sesi lain.

1. **Klien langganan** (`clients/Regulars`, `config/regulars`). Dihitung per orang yang bicara atas nama kliennya, hanya sesi bagus. 3, 8, 20 sesi: +10, +20, +30 persen bayaran. Setiap klien kedua adalah orang yang paling kenal pemain. Pindah kota memulai dari nol, supaya bonusnya tidak menumpuk selamanya. Band istimewa tidak ikut.
2. **Setiap kota punya satu klien dan satu alat musik sendiri.** Klien itu tidak pernah datang di kota lain (`City.clients`). Alatnya berdiri di Music Store untuk semua, supaya pemain melihat apa yang menunggu di kota berikutnya, tetapi server hanya menjualnya kepada yang tinggal di sana (`OTHER_CITY`). Modelnya dari Part (`art/blender/instruments/cities.py`), tanpa unggahan.
3. **Klien yang menyukai kota atau gaya datang lebih sering hanya kalau bisa dilayani.** Tanpa ini klien kota memenuhi antrean sebelum alatnya terbeli.
4. **Sebelas pencapaian** (`config/achievements`), tanpa hadiah apa pun, dan tidak satu pun bisa dibeli dengan Robux. Lencana Roblox opsional: nomor 0 berarti Roblox tidak pernah ditanya.
5. **Papan peringkat** berbentuk kaset raksasa di taman, x -62. Datanya di OrderedDataStore: `TopCollection_v1`, dan `TopSessions_v1_<minggu>` yang mulai kosong setiap Senin (UTC). Kuncinya nomor pengguna; kalau Roblox meminta data seseorang dihapus, hapus kunci itu di kedua tempat. Alat dari menu Admin tidak dihitung.
6. **Angka yang berubah:** drum kit 3.000 menjadi 2.200, bass 1.000 menjadi 800, mixer 8 kanal 3.500 menjadi 2.400, dan alat Recording Studio beserta Pop Group terbuka di reputasi 550 (tadinya 700). Penyebab jeda 13 menit di Recording Studio adalah reputasi, bukan uang. Simulator, setelah dibangun sampai terisi: Band Room 10 menjadi 7 menit, Recording Studio 13 menjadi 4 menit. Kota pertama 116 menjadi 112 menit, kota kedua 98 tetap 98, kota ketiga 91 menjadi 87.
7. **Simulator** sekarang mengisi Recording Studio dengan daftar yang sama dengan saran HUD, dan menghitung klien langganan.
8. **Bayaran klien yang belum bisa dilayani** di daftar sekarang dihitung untuk ruang yang disebut di bawahnya. Tadinya terlalu rendah.
9. **Simpanan versi 11** (`regulars`, `achieved`, `week`). Simpanan lama tetap terbuka.
10. **Belum diuji:** papan peringkat dengan DataStore sungguhan (API Studio mati), lencana, HP sungguhan, dan model orang yang diimpor (uji coba memakai berkas tanpa folder `Assets`).

## 2026-12-27 — D72. Dua belas hiasan baru (tahap A dari kunjungan studio)

Pemilik memilih "Hiasan dulu" dari `PLAN_KUNJUNGAN.md`. Cabang `hiasan`, dari `revisi-9`.

1. **Isinya:** Set List, Tempo Clock, Road Case, Pick Rug, Drum Planter, Gig Posters, Piano Key Rug, Gold Record, Record Shelf, Lounge Sofa, Stage Lamp, Guitar Rack. Harga 90 sampai 1,5 juta Cash, terbuka dari reputasi 5 sampai 700, jadi setiap studio punya hiasan baru untuk dikejar. Semuanya di satu tempat: `config/furnishings`.
2. **Dari Part, tanpa unggahan** (`art/blender/instruments/decor.py`), 21 sampai 76 Part per barang. Tidak ada yang bercahaya (D61, D62); Stage Lamp hanya pajangan.
3. **Berbeda dari rancangan:** poster kota diganti Gig Posters, karena gambar yang berubah menurut kota butuh cara membangun yang lain.
4. **Ekonomi tidak berubah.** Comfort 1 sampai 2 per barang, dan bayaran klien sudah punya batas Comfort. Hiasan mahal hanya untuk gaya.
5. **Instrument Hall bertambah satu baris** di belakang (z 130) dan tokonya 13 stud lebih panjang.
6. **Barang dinding yang tebal** digantung lebih ke depan (`studio/Layout`), supaya tidak tenggelam di balik panel akustik.
7. **Kesalahan lama di alat pengubah model:** rotasi ditulis tiga angka di belakang koma, sehingga bagian yang panjang miring dua derajat. Sekarang lima angka. Alat musik lama belum dibuat ulang karena bagiannya pendek dan miringnya tidak terlihat.
8. **Tes trading acak peka terhadap beban.** `TradeService.spec` memakai jam yang dipercepat dan gagal sekali saat simulator berjalan bersamaan dengan semua tes. Sendirian selalu lulus. Jangan jalankan `tools/pace` bersamaan dengan semua tes.
9. **Dicoba di Studio:** kedua belas barang dibeli, ditaruh sekaligus di Practice Room, dan dilihat dari dalam. HP sungguhan belum.

## 2026-12-27 — D73. Gedung Music Store baru: koper gitar dengan gitar neon

Desain dari sesi desain (Figma, halaman "Music Store baru"), menurut pesan sesi itu atas permintaan pemilik: "lakukan design ulang terhadap music store ... berikan gambar gitar di atas music storenya, berikan efek glow." Cabang `music-store`, dari `hiasan`.

1. **Bentuknya** koper gitar terbuka. Toko dan Instrument Hall ada di bagian bawahnya, stiker keempat kota menempel di dinding luar, dan di tutupnya tergantung gitar dengan garis neon. Lantai, perabot, papan bagian, barang, dan titik teleport tidak berubah.
2. **Bentuknya berupa data** (`server/lib/MusicStoreParts`, dibuat `art/music-store/to_parts.py` dari `store.py` milik sesi desain) dan dibangun `lib/StoreCase`. Kalau panjang Instrument Hall berubah, ubah `D` di `store.py`; `tests/StoreCase` mengingatkan.
3. **Cahayanya lebih lemah dari usulan desain,** karena pemilik dua kali mengeluhkan silau (D61, D62): hanya tabung dan senar yang Neon, lampunya terang 0,7 dengan jangkauan 9 stud. Warna tabung lebih gelap dari desain (#D27015), karena Neon membuatnya lebih terang dan kekuningan.
4. **Pendar di beludru tidak memakai `halo.png`,** karena mengunggahnya butuh izin pemilik. Sebagai gantinya setiap layar menggambar tujuh garis tembus pandang mengikuti bentuk gitar (`client/world/StoreWorld`, Path2D). Dari dekat ada sinar tipis di sudut-sudutnya. Kalau pemilik mengizinkan unggahan, gambar itu lebih halus.
5. **Path2D di permukaan dunia:** warna dasarnya hitam, dan UIGradient mewarnai di atasnya, jadi `Color3` harus putih. `CanvasGroup` tidak menjadi tembus pandang di sana.
6. **Batas part kota hampir habis:** 16.497 dari 16.500. Tulisan di dinding memakai satu lembar per sisi, dan kesebelas lampu bergantung pada satu part, supaya muat. Bangunan berikutnya di kota harus menghemat dulu di tempat lain.
7. **Ikut diperbaiki:** kotak-kotak bawaan `Baseplate` Roblox yang samar terlihat di atas rumput sekarang disembunyikan (`lib/Scenery`).
8. **Dicoba di Studio:** dari halaman toko, ujung jalan, samping, dalam toko, dan Instrument Hall, siang hari; pendarnya juga di Electro City. Belum di HP. Senar yang menyala bergantian (usulan sesi desain) tidak dibuat.

## 2027-01-02 — D75. Enam band Epic terakhir, dengan gaya baru

Permintaan pemilik: "kerjakan band istimewa berikutnya. gunakan style yang lebih baik." Cabang `band-epic`, dari `music-store`. Nomor D74 dipakai bahasa Indonesia di cabang `bahasa-indonesia`.

1. **Gaya barunya.** Tujuh belas band lama berupa balok abu-abu tanpa wajah (D14) dengan kit kostum bersama (D17). Mulai sekarang setiap band memakai tempat asalnya, dan aturannya:
   - setiap orang punya wajah, mata yang berkedip, dan ukuran badan sendiri;
   - baju bersisi datar dan bersudut, kepala dan tangan membulat;
   - satu bentuk rambut atau topi yang besar per orang, sehingga dikenali sebagai siluet hitam;
   - satu cahaya hidup per band.

   Untuk band baru, aturan ini menggantikan "abu-abu tanpa wajah" di D14 dan kit kostum di D17. Warna grade, pelat, dan pajangannya tetap.
2. **Bandnya,** 21 orang:

   | Band | Bermain seperti | Anggota | Menjual | Tempat asal |
   |---|---|---|---|---|
   | Clinker Loom | `metal_four` | Tarn, Cog, Sable, Hob | Snare | pengecoran logam tua |
   | Indigo Parlor | `jazz_quartet` | Opal, Basil, Dov, Pim | Mic | ballroom hotel yang sudah tutup; mereka hantunya |
   | Aphelion Desk | `synth_duo` | Orla, Blaise, Selby, Tilda | Synth | planetarium: planet, matahari, bulan, komet |
   | Bitrate Beacon | `synth_duo` | Bo, Wick | Controller | mercusuar dengan konsol bekas |
   | Penthouse Curfew | `cover_band` | Coral, Dorian, Gio, Tess | Keyboard | atap gedung, tahun 80-an |
   | Static Porch | `podcast_duo` | Gus, Maude, Emmet | Mic | teras rumah penyiar radio |

   Dengan ini kesepuluh band Epic lengkap. Penthouse Curfew memakai `cover_band`, bukan `pop_group`, supaya band Epic tidak dibayar lebih dari band Legendary.
3. **Dari Part, tanpa unggahan.** `art/bands/` menulis bentuknya sebagai teks, `shared/ui/BandArt` membangunnya. Panduannya di `art/bands/README.md`, gambarnya di `art/bands/preview.jpg`. Batasnya 160 part per orang, 110 per alat, dan 170 per pajangan.
4. **Bagian yang bergerak sendiri** (`client/world/Live`): mata, topi yang melayang, lampu mercusuar yang berputar, jendela yang menyala bergantian, asap dari cerobong Hob. Server hanya menuliskannya sebagai atribut, setiap layar menggerakkannya sendiri. Berhenti untuk pemain yang memilih gerak lebih sedikit.
5. **Sendi sendiri per orang.** `world/Pose` menerima ukuran badan, dan hantu melayang tanpa melangkah. Klien biasa dan band lama bergerak persis seperti sebelumnya: 36.288 posisi dibandingkan, selisihnya 0.
6. **Lampu sorot grade tidak menembus band baru.** Sorot itu mewarnai wajah mereka jadi hijau. Mereka hanya mendapat lingkaran di lantai dan pelat namanya. Band lama tetap memakai sorot.
7. **Warna yang menyala dikoreksi** (`shared/ui/Neon`). Neon di Roblox jauh lebih terang dari warnanya: oranye terlihat kuning lemon dan jendela jadi putih silau. Diukur di Studio dengan 216 warna, pada dua setelan warna Studio ("Default" dan "Retro"). Baru dipakai band ini; lampu lain di game tidak diubah.
8. **Di tampilan Wire** band baru dibuat lebih tembus pandang (0,93, yang lain 0,65), karena banyak part bertumpuk menutupi colokan.
9. **Ekonomi tidak bergeser.** Simulator 120 menit, sebelum dan sesudah: waktu membuka tiap studio berbeda paling banyak 2 menit, dan band Epic tetap datang rata-rata 1,3 kali.
10. **Nama dicek ulang** di internet pada 2 Januari 2027: tidak ada band dengan nama yang persis sama. Merek dagang belum dicek.
11. **Dicoba di Studio:**
    - Clinker Loom satu sesi penuh: datang, duduk, diterima, bermain, membayar.
    - Keenam band berjalan, duduk, dan bermain dengan kode game, 21 orang sekaligus: 60 frame per detik di laptop, 0,6 milidetik per frame untuk satu band.
    - Daftar klien, kartu penawaran alat, dan keenam pajangan dengan nomor serinya.

    **Belum dicoba:** di HP, dan sesi penuh kelima band yang lain.
12. **Yang tersisa:** 17 band Rare, dan membuat ulang 17 band lama dengan gaya ini kalau pemilik mau.

## 2027-01-02 — D76. Tujuh belas band istimewa lama dibuat ulang

Permintaan pemilik: "redesign juga band yang sebelumnya sudah ada. karena designnya pasti akan kalah dengan design terbaru. padahal grade yang ada di dalam game bisa terbilang sudah lebih tinggi." Cabang `band-redesign`, dari `band-epic`.

1. **Yang dibuat ulang:** 53 orang, 17 alat, dan 17 pajangan dengan gaya D75: 1 Mythical, 4 Legendary, 4 Epic, dan 8 Rare. Sekarang ke-23 band di game dibuat dengan cara yang sama, jadi "abu-abu tanpa wajah" (D14) dan kit kostum bersama (D17) tidak berlaku lagi untuk band mana pun. Gambarnya: `art/bands/preview.jpg`.
2. **Yang tetap:** nama band dan anggota, ceritanya, warna dasarnya, tanda khas alatnya, pemain apa memegang apa, harga, peluang, pasokan, dan simpanan pemain.
3. **Tangga grade.** Band yang lebih langka sekarang terlihat lebih langka:

   | Grade | Orang dan alat | Lantai di bawah mereka | Batas part: orang, alat, pajangan |
   |---|---|---|---|
   | Rare | wajah dan kostum sendiri, tanpa cahaya | satu lingkaran | 136, 90, 136 |
   | Epic | satu cahaya hidup | dua lingkaran | 180, 110, 170 |
   | Legendary | siluet lebih besar, satu benda besar yang bergerak, dua warna cahaya | dua lingkaran, goresan yang berputar, percikan | 200, 150, 230 |
   | Mythical | hampir semuanya bergerak, tetes cahaya mengitari mereka | tiga lingkaran, dua cincin berlawanan arah, percikan | 252, 170, 300 |

   Tes menjaga aturan ini: band Rare tidak menyala sama sekali, Legendary punya sedikitnya dua warna cahaya, dan Mythical tiga.
4. **Tempat asal yang mereka pakai:**

   | Band | Grade | Yang dipakai |
   |---|---|---|
   | Tidebell | Mythical | pasang laut: gaun ombak dengan lira sebesar pintu, lonceng yang ditinggali, kerang nautilus |
   | Copper Howl | Legendary | malam konser di kota tembaga: kepala serigala, syal panjang, terompet pabrik, simbal seperti bulan |
   | Lantern Quarter | Legendary | klub bawah tanah: topi lentera, tutup piano, kontrabas di punggung, lampion kertas |
   | Neon Abacus | Legendary | toko kalkulator bekas: manik sempoa di rambut, di bahu, dan di badan |
   | Starling Avenue | Legendary | atap rumah tempat jalak berkumpul: sayap, tudung berparuh, rok langit malam |
   | Ember Turbine | Epic | bengkel mesin jet: dua mesin di bahu, sirip pendingin, knalpot, baling-baling |
   | Moonlit Tram | Epic | trem terakhir: rok berupa gerbong, kondektur dengan halte dan bulannya |
   | Sugar Satellite | Epic | siaran dari luar angkasa: pita panel surya, helm kaca, rambut yang dikitari satelit |
   | Juniper Ferry | Epic | kapal penyeberangan: topi berupa kapal, kapten dengan kemudi |
   | Brittle Coil | Rare | band garasi: semuanya ditambal lakban |
   | Tin Basilisk | Rare | daur ulang: mahkota, ember, sisik, dan tong dari kaleng |
   | Brine Fins | Rare | pantai: papan selancar, alat selam, pelampung, baju hiu |
   | Saffron Quay | Rare | dermaga sore: mantel kuning, peti ikan, rok senja |
   | Cobalt Tea Room | Rare | rumah teh: topi teko yang berasap, topi cangkir, lima cangkir di kepala |
   | Vault Daybreak | Rare | ruang besi bank: pintu besinya, dan matahari di baliknya |
   | Gumdrop Signal | Rare | toko permen: rambut permen jeli, permen bungkus, dan lolipop |
   | Willow Bench | Rare | bangku taman: mahkota dahan willow, topi bunga daisy, keranjang piknik |
5. **Satu jalur untuk semua band.** Penanda `made` di `config/bands`, sorot lampu grade, dan salinan model band di `UiModels` dihapus. Model band yang dulu diimpor ke folder `Assets` di place tidak dipakai lagi. Pemilik boleh menghapusnya di Studio, atau membiarkannya: pemain tidak mengunduhnya.
6. **Nama yang hilang diperbaiki.** Roblox tidak menggambar tulisan yang menempel pada part yang tertutup part lain. Nama beberapa anggota band D75 (misalnya Sable) karena itu tidak pernah terlihat. Nama dan pelat grade sekarang menempel pada part tak terlihat di atas topi. Cabang `band-epic` masih punya kesalahan ini.
7. **Aura di pedestal (D54) disetel ulang.** Lampunya mewarnai benda yang dipajang: Tidebell yang pirus dan mutiara terlihat merah muda semua, dan alat Legendary kuning. Lampu itu sekarang sekitar seperdelapannya, garis tepi di sekeliling bendanya dihapus, dan warnanya dikoreksi dengan `ui/Neon`. Cincin di tanah, percikan, lingkaran di atas, dan berkas cahaya tetap ada.
8. **Kesalahan lama pada aura diperbaiki.** Alat yang baru ditaruh di pedestal naik dari bawah tanah, dan auranya dibuat sebelum sampai di atas, lalu tertinggal di bawah tanah. Sekarang aura menunggu sampai alatnya berdiri.
9. **Beban.** Satu band memakan 0,24 sampai 0,99 milidetik per frame di laptop, paling berat Tidebell. Orang yang lebih jauh dari 48 stud digerakkan di setiap frame kedua, dan lebih dari 110 stud di setiap frame ketiga. Membuka koleksi berisi 23 alat: satu frame terpanjang 77 milidetik.
10. **Dicek di Studio** dengan kode game sendiri: ke-23 band bermain di panggung uji dengan nama, pelat, dan lantainya; sesi penuh Copper Howl dan Tidebell; ketujuh tempat pajangan termasuk kolam Mythical dengan nomor serinya; daftar klien, daftar koleksi, dan potret semua juru bicara; tampilan Wire dengan Copper Howl di dalam ruangan.

    **Belum dicoba:** di HP, sesi penuh band yang lain, dan beberapa pemain sekaligus. Simulator ekonomi tidak dijalankan, karena tidak ada harga, bayaran, atau peluang yang berubah.
11. **Yang tersisa:** 17 band Rare di daftar (GDD 16.0).

## 2027-01-02 — D77. Musik saat band bermain, dan tombol suara

Pemilik: "lanjut progres berikutnya". Claude memilih musik, karena game tentang studio musik ini masih sunyi saat sesi (audit B1, B2, C14; GDD bagian 11). Rencananya di `PLAN_MUSIK.md`, cabang `session-music`, dari `band-redesign`.

1. **Yang terdengar mengikuti kabelnya.** Sinyal yang cukup terdengar jernih. Di bawah sasaran klien, nada tinggi dan rendahnya hilang, lalu suaranya pecah. Tanpa kabel, sesi sunyi. Kalau kabel dicabut atau dipasang saat sesi berjalan, bunyinya ikut berubah dalam satu detik.
2. **Dinding meredam.** Di dalam studio dan di tampilan Wire lagunya penuh. Di luar pelan dan teredam, dan hilang setelah 60 studs.
3. **Hanya satu lagu pada satu waktu:** studio yang ada di layar, lalu studio tempat pemain berdiri, lalu yang terdekat. Dua lagu bersamaan hanya jadi bising. Pergantiannya memudar.
4. **Server menulis lagu, waktu mulai, dan mutu sinyal** pada orang pertama di band (`Song`, `SongAt`, `SongShare`). Semua pemain mendengar bagian lagu yang sama, juga tamu di plot orang lain. Tidak ada remote baru untuk ini.
5. **Satu lagu per jenis klien (15) dan per band istimewa (23).** Band tanpa lagu sendiri memakai lagu jenis kliennya. Semuanya instrumental.
6. **Tombol suara** di sebelah kolom kiri, bergantian: semua, tanpa musik, tanpa suara. Langkah kaki ikut. Pilihannya disimpan (simpanan versi 12, `sound`; remote `RequestSound`). Semua bunyi lewat dua `SoundGroup` (`world/Mixer`).
7. **Sumber lagu:** Stable Audio 3 Small Music, dijalankan di laptop seperti D70. Alatnya di `art/music/`. Pemilik memakai nomor 1 dari tiga percobaan untuk semua 38 lagu, lalu mengizinkan unggahannya. Diunggah gratis ke akun pemilik pada 3 Jan 2027 sebagai `encore_songs_1` (125532989235530), `encore_songs_2` (119324498655170), dan `encore_songs_3` (130508107812728).
8. **Dicek di Studio 2 Jan 2027** dengan trek buka kotak sebagai pengganti lagu: di dalam keras 0,35, di luar 0,08 dengan nada tinggi -36 dB; kabel buruk -22 dB dengan distorsi 0,46; berpindah bolak-balik antara dua studio memudar dan kembali ke posisi lagu yang benar; ketiga keadaan tombol.

   **Lagu aslinya dicek di Studio 3 Jan 2027:** ketiga berkas termuat (paling lama 5,9 detik untuk pertama kali), ke-38 lagu ada di tempatnya dengan jeda yang sunyi di antaranya, dan sesi klien biasa maupun Tidebell memainkan lagunya sendiri dengan selisih paling banyak 0,1 detik dari waktu server. Saat lagu terdekat berhenti, studio lain terdengar kalau jaraknya di bawah 60 studs. Yang diukur hanya keras dan posisinya; enak tidaknya belum dinilai dengan telinga di dalam game.

   **Belum dicoba:** HP, dua pemain di satu server, dan pilihan tombol setelah keluar dan masuk lagi dengan simpanan Roblox sungguhan (baru lewat tes).
