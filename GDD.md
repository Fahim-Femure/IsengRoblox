# GDD — Studio Rental Tycoon (working title)

Status: draft v0.1 (hasil brainstorming, belum divalidasi dengan pemain).
Semua angka di dokumen ini adalah **nilai awal untuk disetel ulang** setelah ada data playtest. Simpan sebagai config, jangan hardcode.

---

## 1. Ringkasan

**Genre:** tycoon solo-friendly dengan sistem simulasi sinyal audio.
**Platform:** Roblox (PC, mobile, tablet; mobile-first untuk UI).
**Pitch satu kalimat:** Kelola bisnis penyewaan studio band dari satu ruangan kecil sampai jaringan studio antar kota, dengan sambungan kabel dan alur sinyal audio yang benar-benar berpengaruh pada kepuasan klien.

**Pilar desain**
1. **Solo-first.** Seluruh game bisa dimainkan tanpa pemain lain. Fitur sosial hanya opsional.
2. **Logika musik yang nyata tapi ramah.** Sambungan sinyal itu bermakna, tetapi tidak boleh menjadi pekerjaan administrasi. Ada mode bantuan dan otomatisasi.
3. **Keputusan, bukan sekadar klik.** Pemain mencocokkan studio dengan klien dan memilih spesialisasi.
4. **Progres jangka panjang.** Studio bertingkat, spesialisasi, lalu prestige lewat cabang kota baru.
5. **Monetisasi adil.** Pembelian mempercepat atau mempercantik, tidak mengunci progres inti.

**Target pemain (hipotesis, perlu divalidasi):** remaja dan dewasa muda yang menyukai tycoon dan musik, serta pemain 18+ yang menyukai game simulasi/manajemen.

**Pembeda dari kompetitor:** tycoon musik di Roblox sudah ada (tycoon bertema band berlantai, simulator label/manager, singer-songwriter tycoon, Music Festival Tycoon dari Live Nation). Belum teridentifikasi yang berfokus pada bisnis rental studio dengan simulasi sinyal. Verifikasi ulang sebelum rilis.

---

## 2. Core loop

**Loop menit-ke-menit (30–120 detik per siklus)**
1. Klien datang dan menyampaikan kebutuhan (alat, jumlah channel, toleransi noise).
2. Pemain memeriksa studio: apakah alat dan sambungan sudah memenuhi kebutuhan?
3. Pemain menyambung atau memperbaiki kabel (atau sistem otomatis melakukannya jika sudah di-upgrade).
4. Klien memulai sesi; pemain melihat indikator kualitas sinyal.
5. Sesi selesai; pemain dibayar sesuai kualitas, lalu mendapat reputasi.

**Loop sesi (10–30 menit)**
Kumpulkan uang → beli alat/kabel/upgrade → naikkan kapasitas dan kualitas → ambil klien yang lebih besar → buka studio berikutnya.

**Loop jangka panjang (berhari-hari)**
Bangun beberapa studio → pilih spesialisasi → capai syarat prestige → buka cabang kota baru dengan bonus permanen → ulangi dengan strategi berbeda.

---

## 3. Sistem sinyal (inti game)

### 3.1 Prinsip
- Alur sinyal: **sumber → kabel → pengolah (opsional) → mixer/interface → output**.
- Logika dihitung oleh modul **murni dan dapat diuji** (tanpa Instance Roblox) agar bisa dites otomatis.
- Server adalah otoritas. Klien hanya meminta aksi; server memvalidasi.

### 3.2 Model data

```
Device {
  id, type, tier, ports: Port[], qualityFactor (0..1), channelsProvided?, powerDraw
}
Port {
  id, direction: "in" | "out", connector: ConnectorType, signalClass: SignalClass
}
Cable {
  id, tier, connectorA, connectorB, lengthStuds, noiseFactor (0..1), cost
}
Connection { fromPortId, toPortId, cableId }
```

**ConnectorType (MVP):** `XLR`, `TS_QUARTER` (1/4" mono, instrumen), `TRS_QUARTER` (1/4" seimbang/headphone), `SPEAKER`, `POWER`.
Fase berikutnya: `USB`, `MIDI`, `RCA`.

**SignalClass:** `MIC` (level rendah), `INSTRUMENT` (impedansi tinggi), `LINE`, `SPEAKER_LEVEL`.

### 3.3 Aturan sambungan
Sebuah sambungan valid jika:
1. Satu port `out` terhubung ke satu port `in`.
2. Konektor kabel cocok di kedua ujung (atau memakai adaptor yang dimiliki).
3. Kelas sinyal kompatibel, atau ada perangkat penengah:
   - `INSTRUMENT` → butuh DI box, pedal, preamp, atau input instrumen pada mixer.
   - `MIC` → butuh preamp/channel mic (mixer atau interface).
   - `LINE` → boleh langsung ke input line.
   - `SPEAKER_LEVEL` hanya ke speaker, tidak ke mixer.
4. Port hanya menerima satu kabel.
5. Perangkat aktif punya daya (`POWER`) dan total beban tidak melebihi kapasitas power strip.

Ketidakcocokan level punya dua tingkat (`DECISIONS.md` D1):
- **Error (ditolak):** `SPEAKER_LEVEL` ke input selain speaker.
- **Warning (diterima, skor turun lewat `levelMatchFactor` dari config):** misalnya instrumen langsung ke input line.

Gitar masuk ke mixer lewat amp: port Line Out (LINE) pada amp (D2). Jumlah channel per alat ada di config, drum kit = 3 (D5).

Aturan yang gagal menghasilkan **kode penyebab** (contoh `CONNECTOR_MISMATCH`, `LEVEL_MISMATCH`, `NO_POWER`) untuk dipakai UI memberi petunjuk.

### 3.4 Kualitas sinyal
Untuk setiap alat yang dipakai klien, hitung `pathScore` dari jalur sampai output rekaman/monitor:

```
pathScore = 100
          * product(device.qualityFactor di jalur)
          * product(1 - cable.noiseFactor di jalur)
          * levelMatchFactor            -- 1.0 jika kelas sinyal cocok, kurang jika dipaksa
          * roomFactor                  -- dari akustik ruangan (fase 2)
```

`studioSignalScore` = rata-rata berbobot `pathScore` tiap alat yang dipakai klien (bobot lebih tinggi untuk alat utama seperti vokal).

**Kejadian gangguan (opsional, fase 2):** dengung (hum) jika kabel power dan kabel sinyal terlalu dekat; feedback jika mic menghadap speaker; clipping jika gain terlalu tinggi.

### 3.5 Mini-game penyambungan (UX)
- Mekanik: sentuh/klik port, lalu sentuh port tujuan. Kabel tergambar otomatis (spline). Tidak perlu drag presisi.
- Port diberi **kode warna dan bentuk** per konektor (juga untuk pemain buta warna).
- Saat satu port dipilih, semua port yang cocok **menyala**.
- **Mode bantuan:** tombol "Sarankan sambungan" menunjukkan langkah berikutnya.
- **Otomatisasi:** upgrade patch panel, teknisi, atau "auto-patch" menyambung sendiri sesuai kebutuhan klien.
- Mobile: target sentuh minimal 44 px (equivalent), tanpa hover, zoom kamera sederhana ke rak perangkat.

---

## 4. Klien (twist 1)

### 4.1 Archetype (fiktif, tidak memakai band nyata)
| Archetype | Alat wajib | Min. channel | Toleransi noise | Volume | Bayaran dasar |
|---|---|---|---|---|---|
| Solo Acoustic | 1 mic vokal, 1 gitar akustik | 2 | rendah | rendah | rendah |
| Podcast Duo | 2 mic | 2 | sangat rendah | rendah | rendah |
| Garage Duo (D11) | 1 gitar listrik (lewat amp), 1 mic vokal | 2 | sedang | sedang | rendah |
| Punk Trio | drum, 2 gitar, bass, 1 mic | 7 | tinggi | tinggi | sedang |
| Cover Band | drum, gitar, bass, keyboard, 2 mic | 8 | sedang | sedang | sedang |
| Synth Duo (D43) | 1 synth, 1 controller, 1 mic | 3 | rendah | sedang | sedang |
| Jazz Quartet (D43) | piano, bass, drum, 1 mic kondenser | 7 | rendah | rendah | tinggi |
| Metal Four-piece | drum, 2 gitar, bass, 1 mic | 7 | tinggi | sangat tinggi | tinggi |
| Pop Group (VIP) | 4 mic, keys, pemutar backing track (D11) | 10 | sangat rendah | sedang | sangat tinggi |

Archetype baru tinggal menambah data (JSON/Luau table) tanpa mengubah kode.

### 4.2 Kepuasan dan hasil
```
satisfaction = 0.5 * signalFit        -- studioSignalScore terhadap target klien
             + 0.3 * equipmentFit     -- alat wajib terpenuhi, kapasitas channel
             + 0.2 * environmentFit   -- kenyamanan, dekorasi, akustik
```
- `satisfaction >= 0.85`: bonus bayaran + reputasi + peluang klien merekomendasikan.
- `0.60 – 0.85`: bayaran normal.
- `< 0.60`: bayaran dipotong, reputasi turun.
- Klien yang tidak bisa dilayani (alat kurang) pergi tanpa bayar dan tidak menghukum berat, supaya tidak frustrasi.
- "Bisa dilayani" berarti semua alat wajib ada dan masing-masing bisa disambung sampai speaker, termasuk dayanya (D40).

### 4.3 Jadwal dan antrean
- Antrean klien berdasarkan reputasi dan spesialisasi studio. Minimal satu klien di antrean bisa dilayani studio yang kosong (D39).
- Satu klien aktif per studio; semua studio boleh jalan bersamaan (D38).
- Pemain boleh menolak klien (tanpa penalti kecil di awal) untuk menunggu klien yang cocok.
- Klien kembali jika puas: setelah 3, 8, dan 20 sesi bagus di satu kota seseorang jadi Regular, Friend, lalu Superfan, dan membayar 10, 20, 30 persen lebih (D71).

---

## 5. Studio dan spesialisasi (twist 3)

### 5.1 Struktur
- Setiap pemain punya **plot pribadi** satu lantai yang melebar ke samping: setiap studio baru membuka satu lahan baru, sampai 5 studio (D24, menggantikan D23). Satu server berisi beberapa plot berdampingan di jalan bersama (nilai awal 6). Hanya pemiliknya yang bisa mengubah plot; pemain lain hanya bisa melihat fasad dan pajangan (D21, `MAP.md`).
- Satu plot bisa berisi hingga 5 studio pada versi awal.
- Alat, mixer, power, dan dekorasi **ditaruh bebas** di lantai studio dan bisa diputar (D36). Hanya pintu yang harus tetap kosong.

### 5.2 Tahap studio
1. **Garage Booth:** 1 mic, 1 kabel XLR, mixer sangat kecil. Tutorial.
2. **Practice Room:** tambah gitar, amplifier, mixer 4 channel.
3. **Band Room:** drum, bass, mixer 8 channel, power strip.
4. **Recording Studio:** interface, monitor, perawatan akustik.
5. **Pro Studio:** patch panel, ruang kontrol. Mixer besar dan ruang kontrol sudah ada sejak studio 4 (D44).

### 5.3 Spesialisasi (dipilih per studio)
| Spesialisasi | Bonus | Alat khas | Klien utama |
|---|---|---|---|
| Rock | + bayaran band keras, toleransi noise | amp, drum kit | Punk, Metal, Cover |
| Akustik/Jazz | + bonus kepuasan, akustik | mic kondenser, piano | Solo, Jazz |
| Elektronik | + bayaran untuk sinyal di atas target (D43) | synth, controller | Synth Duo |
| Podcast/Voice | + kecepatan sesi | mic broadcast | Podcast |

Mengubah spesialisasi dikenai biaya (tidak gratis) agar keputusan terasa bermakna.

---

## 6. Prestige: Cabang Kota Baru (twist 6)

- Syarat awal (nilai tunggu): minimal 4 studio, reputasi tertentu, jumlah sesi selesai.
- Aksi: reset studio dan uang; pertahankan **Brand Equity** dan item kosmetik.
- Brand Equity = mata uang permanen. Dibelanjakan di pohon bonus: pendapatan, slot awal, teknisi otomatis, diskon alat, kecepatan klien.
- Setiap kota punya tema (visual + klien):
  1. Kota Rock
  2. Kota Jazz
  3. Kota Elektronik
  4. Kota Pop
- Kota baru membuka archetype baru dan alat baru, bukan sekadar pengganda angka. Sejak D71: Rock City Organ Trio dan organ, Jazz City Vibes Duo dan vibraphone, Electro City Theremin Duo dan theremin, Pop City Keytar Duo dan keytar.

---

## 7. Ekonomi

### 7.1 Mata uang
- **Cash** (soft currency, hasil sesi).
- **Reputation** (naik/turun, membuka klien dan studio).
- **Brand Equity** (permanen, prestige).
- **Robux** (hanya untuk pembelian pemain, bukan mata uang internal).

### 7.2 Rumus
```
payout = basePay(archetype)
       * satisfactionMult              -- 0.5 .. 1.5
       * specializationMult            -- 1.0 .. 1.4
       * (1 + prestigeBonus)
       * (1 + passBonus)               -- game pass 2x, dst.
```
```
itemCost(n) = baseCost * growth^(n-1)   -- growth 1.15 .. 1.30, per jenis item
```

### 7.3 Tabel awal (nilai awal untuk disetel)
| Item | Biaya | Efek |
|---|---|---|
| Mic dinamis | 50 | +1 channel mic, kualitas 0.85 |
| Kabel XLR basic | 10 | noise 0.15 |
| Kabel XLR premium | 80 | noise 0.05 |
| Gitar + amp | 250 | channel instrumen, kualitas 0.8 |
| Mixer 4ch | 400 | 4 channel |
| Mixer 8ch | 1.800 | 8 channel |
| Studio 2 | 1.200 | slot baru |
| Studio 3 | 6.000 | slot baru |

Pedoman kasar: pembelian pertama dalam 30–60 detik; upgrade penting setiap 3–5 menit pada 30 menit pertama; melambat bertahap setelah itu. **Ukur, jangan percaya angka ini.**

### 7.4 Offline earnings (fase 2)
Pendapatan offline dibatasi (mis. maksimal 2 jam dari kapasitas) agar tidak merusak ekonomi dan tidak menimbulkan kesan "game bermain sendiri".

---

## 8. Monetisasi

> Aturan Roblox untuk item berbayar acak, iklan, dan pengungkapan bisa berubah. Cek dokumentasi resmi sebelum merilis. **Hindari item berbayar acak.** *Diubah pemilik 25 Des 2026: kotak Encore adalah item berbayar acak, dengan aturan di D56. Sejak D59 isinya menambah reputasi.*

### 8.1 Game Pass (sekali beli)
| Pass | Efek | Catatan |
|---|---|---|
| 2x Cash | pendapatan x2 | paling umum |
| Auto-Patch Technician | menyambung kabel otomatis | menghilangkan tugas manual, tidak mengunci progres |
| Extra Client Slot | klien bersamaan +1 | |
| VIP Studio Skin | kosmetik + tag | |

### 8.2 Developer Products (dapat dibeli berulang)
- Paket cash (kecil/sedang/besar). Juga ditawarkan saat Cash kurang untuk membeli alat legendaris (16.2).
- Skip antrean klien. Tidak boleh memunculkan atau mengacak ulang band legendaris (16.1).
- Reset spesialisasi.
- Booster sementara (mis. 30 menit).

### 8.3 Kosmetik
Dekorasi, poster, lampu panggung, skin alat, tema ruangan. Tidak memengaruhi gameplay.

### 8.4 Prinsip
- Pembelian pertama murah (mis. 49–99 Robux).
- Tidak ada paywall yang memblokir tutorial atau progres inti.
- Semua pembelian divalidasi di server.

### 8.5 Soal DevEx (fakta per Desember 2026, cek ulang)
- Rate standar: **0.0038 USD per Earned Robux** ($114 per 30.000 Earned Robux).
- Rate 18+ khusus pemain AS yang terverifikasi umur: **0.0054**, dengan syarat game memakai avatar R15 saja. Pemain di luar AS tidak mendapat rate ini.
- Persyaratan akun (usia, verifikasi, saldo minimum) dapat berubah; ikuti dokumentasi resmi Roblox.

---

## 9. Progres dan retensi

- **Tutorial (5 menit pertama):** satu mic, satu kabel, satu klien. Pemain merasakan sambungan benar vs salah.
- **Quest harian dan mingguan:** "layani 5 klien rock", "capai kepuasan 90%". Rincian: D41; sejak D69 mulai dari studio pertama.
- **Event musiman:** klien khusus, dekorasi tema.
- **Koleksi:** katalog alat, 11 pencapaian, dan lencana Roblox untuk masing-masing (D71).
- **Papan peringkat:** nilai koleksi tertinggi dan sesi terbanyak minggu ini, di taman (D71). Bukan pendapatan, karena uang setiap kota berlipat seribu. Tidak wajib untuk progres.
- **Kunjungi studio pemain lain (opsional, fase 3):** melihat desain teman tanpa ketergantungan.

---

## 10. UI/UX

### 10.1 Layar utama
- HUD: cash, reputasi, tombol antrean klien, tombol Music Store, tombol Inventory, quest.
- Panel klien: kebutuhan, perkiraan bayaran, tombol terima/tolak.
- Panel studio: kualitas sinyal (indikator warna), daftar masalah dengan petunjuk.

### 10.2 Mode penyambungan
Kamera mendekat ke rak, port bercahaya, kabel animasi, umpan balik suara kecil (klik/pop) saat sambungan benar atau salah.

### 10.3 Aksesibilitas
- Kode warna + bentuk.
- Teks dapat diperbesar.
- Dukungan gamepad (fase 3).
- Bahasa: Inggris sebagai default publik; siapkan lokalisasi (Indonesia sebagai kandidat pertama).

---

## 11. Audio dan seni

- **Gaya visual:** low-poly bersih dengan warna hangat, mudah dibaca di layar kecil.
- **Musik:** buatan sendiri atau berlisensi jelas; **jangan memakai lagu atau band nyata**. Nama band, album, dan merek dalam game harus fiktif.
- **SFX:** klik konektor, kabel terpasang, dengung, feedback, kasir.
- **Suara klien:** loop latihan pendek yang berubah kualitas sesuai `studioSignalScore` (bagus: bersih; buruk: noise). Pemutarnya ada sejak D77.

---

## 12. Arsitektur teknis (ringkas)

### 12.1 Prinsip
- Server-authoritative; klien hanya mengirim intent.
- Logika inti di modul murni (`shared/signal`), tanpa dependensi Instance, mudah diuji.
- Data dan balance di config terpisah (`shared/config`).
- Semua remote divalidasi: tipe, rentang, rate limit, kepemilikan plot.

### 12.2 Struktur proyek (Rojo)
```
default.project.json
src/
  server/
    init.server.luau
    services/
      PlotService.luau
      DeviceService.luau
      SignalService.luau
      ClientService.luau
      EconomyService.luau
      ProgressionService.luau
      SaveService.luau
      MonetizationService.luau
  client/
    init.client.luau
    controllers/
      UIController.luau
      WiringController.luau
      CameraController.luau
  shared/
    signal/            -- logika murni
    config/            -- devices, cables, clients, balance
    types.luau
tests/
```

### 12.3 Data pemain (skema awal)
```
PlayerData {
  version: number,
  cash: number, reputation: number, brandEquity: number,
  studios: { [studioId]: { tier, specialization, devices, connections } },
  city: string,
  unlocks: { ... },
  quests: { ... },
  purchases: { ... },
  collection: { [serialId]: { itemId, serial, acquiredAt, source } },  -- 16.2, unique serials
  stats: { sessions, revenue, ... }
}
```
- Gunakan library session-locking yang aktif dirawat (mis. ProfileStore) atau implementasi DataStore dengan lock; **verifikasi library terbaru**.
- Versi skema + migrasi sejak awal.

### 12.4 Keamanan
- Jangan percaya klien soal harga, saldo, atau hasil sesi.
- Rate limit pada remote penyambungan.
- Validasi grafik sambungan di server (siklus, port ganda, konektor).
- Alat legendaris dan trading: lihat 16.3 (transfer atomik, session lock, serial unik, log).

### 12.5 Performa
- Plot per pemain dengan streaming aman; batasi jumlah Instance per studio.
- Kabel digambar di klien dari data, bukan banyak part fisik di server.

### 12.6 Telemetri
Catat: tutorial selesai, waktu ke pembelian pertama, titik berhenti, retensi D1/D7/D30, konversi pembelian, alat yang paling sering dibeli, kegagalan sambungan terbanyak.

---

## 13. Risiko dan mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Sistem sinyal terlalu rumit | pemain baru keluar | tutorial bertahap, mode bantuan, otomatisasi |
| Lingkup produksi besar | proyek mandek | mulai dari prototipe sangat kecil |
| Pasar tycoon padat | sulit ditemukan | identitas jelas (rental studio + sinyal), thumbnail dan ikon kuat |
| Ekonomi tidak seimbang | pemain bosan / terlalu cepat selesai | config terpisah, telemetri, tuning mingguan |
| Hak cipta musik | game dimoderasi | band fiktif, musik orisinal/berlisensi |
| Perubahan kebijakan Roblox | monetisasi terganggu | cek dokumentasi berkala, hindari item acak |
| Aset berat untuk satu orang | jadwal molor | pakai aset low-poly modular, kit bersama |
| Duplikasi item atau penipuan lewat trading | ekonomi rusak, pemain pergi | trading baru di M5; transfer atomik, session lock, serial unik, log (16.3) |
| Band legendaris dianggap meniru band nyata | takedown IP | band fiktif orisinal, cek nama sebelum rilis (16.1) |

---

## 14. Di luar cakupan (versi awal)
Multiplayer wajib, item berbayar acak, PvP, rekaman musik buatan pemain (compose), voice chat.
Perdagangan antar pemain **tidak** ada di versi awal. Fitur ini dijadwalkan di M5 (live-ops) dengan aturan di bagian 16.3 (D13).

---

## 15. Pertanyaan terbuka
1. Nama final game.
2. Apakah menargetkan pasar 18+ AS (R15 only, rate lebih tinggi) atau audiens umum global?
3. Siapa yang membuat aset 3D, UI, dan audio?
4. Tingkat realisme sinyal: seberapa dalam (impedansi, gain staging) vs. disederhanakan?
5. Apakah fitur kunjungi studio pemain lain dimasukkan di rilis awal?
6. Peluang kemunculan band legendaris, harga alat legendaris, dan batas pasokan per alat (tentukan dari data playtest).

---

## 16. Band istimewa, koleksi, dan trading (D13, D16)

Lingkup: 16.1 dan 16.2 di M3; 16.3 di M5; 16.4 di M3 (leaderboard bisa menyusul di M5).

Di bagian ini, "band legendaris" dan "alat legendaris" di 16.1–16.4 berlaku untuk **semua grade band istimewa** di 16.0, kecuali disebut lain.

### 16.0 Grade band istimewa (D16)

40 band fiktif orisinal dalam empat grade. Setiap band punya **satu alat khas** dengan grade yang sama.

| Grade | Jumlah band | Kapan bisa muncul | Alat khas (visual) | Pasokan per alat (awal) | Produksi aset |
|---|---|---|---|---|---|
| Rare | 25 | studio tahap 2+ | arketipe dasar + finishing warna band + 1 aksen, **tanpa glow** | 5.000 | murah: kit kostum bersama, ganti warna dan aksesori |
| Epic | 10 | studio tahap 3+, peluang lebih besar untuk spesialisasi yang cocok | 1 detail bentuk unik + 1 mesh glow | 1.500 | sedang: kostum semi-unik |
| Legendary | 4 (1 per kota, D14–D15) | di kota band itu | tier Legendary (D14): bentuk khas + efek tanda tangan | 500 | penuh |
| Mythical | 1 | hanya setelah prestige pertama, di kota mana pun | bentuk sepenuhnya unik, efek beranimasi multi-mesh, pajangan khusus | 50 | penuh + pajangan unik |

Aturan:
- Sejak D76 kolom "Produksi aset" tidak dipakai lagi: setiap band, juga yang Rare, punya kostum sendiri dari Part Roblox. Pembeda tiap grade ada di ART.md §2.4.
- Peluang setiap grade diambil dari config dan dihitung di server. Aturan 16.1 (tidak bisa dipengaruhi Robux) berlaku untuk semua grade.
- Peluang ini gratis, jadi Roblox tidak mewajibkan pengungkapannya. Tetap tampilkan peluang per grade di panel info supaya transparan.
- Urutan peluang: Rare > Epic > Legendary > Mythical. Angkanya ditentukan dari playtest.
- **Harga alat dan nilai katalog naik per grade**, dari config. Pasokan dan pengali kelangkaan menentukan valuasi (16.4).
- Nomor seri berlaku per alat dan global lintas server. Penghitungnya harus atomik (misalnya DataStore `UpdateAsync` atau MemoryStore). Pendekatannya diverifikasi di M3.
- Grade ditampilkan dengan **warna label + nama grade dalam teks**, tidak hanya warna. Warna grade dipakai di UI dan aksen pajangan, tidak di dekat port, dan dibuat berbeda dari warna port (ART.md §4).
- Rilis bertahap: M3 dibuka dengan Mythical 1 + Legendary 4 + Epic 4 + Rare 8. Sisanya (Epic 6, Rare 17) dirilis sebagai konten live-ops di M5.

### 16.1 Band legendaris (NPC langka)
- Klien istimewa dengan peluang kecil muncul di antrean. Semuanya **band fiktif orisinal**: nama, wajah, kostum, dan logo milik kita sendiri. Gaya boleh terinspirasi genre atau era (rock 70-an, grunge, synth-pop), tetapi tidak meniru band nyata yang bisa dikenali.
- Peluang kemunculan diambil dari config dan dihitung **di server**.
- Peluang **tidak bisa dipengaruhi pembelian Robux** dengan cara apa pun: tidak ada luck boost, dan "Skip antrean klien" (8.2) tidak bisa memunculkan atau mengacak ulang band legendaris. Alasan: pembelian yang menaikkan peluang item acak termasuk kebijakan *paid random items* Roblox.
- Peluang boleh naik lewat progres gratis, misalnya reputasi dan tahap studio. Nilainya ditentukan dari playtest.
- Band legendaris tetap memesan sesi biasa (sinyal, kepuasan, bayaran), dan bayarannya lebih tinggi.

### 16.2 Toko alat legendaris
- Saat band legendaris datang, pemilik studio boleh membeli **satu** alat dari band itu selama kunjungan berlangsung.
- Harga dibayar dengan **Cash** (mata uang game). Tidak ada tombol "beli langsung dengan Robux".
- Jika Cash tidak cukup, UI boleh menawarkan **paket Cash** (developer product, 8.2). Pemain membeli mata uang, lalu memakainya untuk membeli alat. Pembelian Robux selalu menghasilkan jumlah Cash yang pasti, jadi bukan item acak.
- Setiap alat legendaris punya **pasokan terbatas dan nomor seri** (misalnya `#012 / 500`), dicatat di server.
- **Hanya kosmetik dan prestise:** tidak menaikkan bayaran, skor sinyal, atau kecepatan. Ini menjaga pilar 5 (bukan pay-to-win).
- Alat legendaris bisa **dipajang di luar studio**, di area pajangan plot yang terlihat oleh pemain lain di server.

### 16.3 Trading dan jual beli antar pemain (M5)
**Sudah dikodekan (D68), belum dicoba dengan pemain sungguhan.** Angka batasnya ada di `config/trade`.

- **Hanya memakai Cash** atau tukar item dengan item. Tidak ada transaksi Robux antar pemain, karena Robux dari developer product masuk ke developer, dan transaksi di luar sistem Roblox dilarang.
- **Kelayakan:** sebelum membuka trading, server memanggil `PolicyService:GetPolicyInfoForPlayerAsync` dan mengecek `IsPaidItemTradingAllowed`. Cash bisa dibeli dengan Robux, jadi semua alat legendaris diperlakukan sebagai item berbayar. Pemain yang tidak memenuhi syarat tidak bisa men-trade-nya, tetapi tetap bisa menyimpan dan memajangnya.
- **Anti duplikasi dan anti penipuan** (wajib sebelum rilis fitur):
  - transfer atomik: kedua sisi tersimpan bersama, atau tidak sama sekali;
  - kedua profil dikunci (session lock) selama trade;
  - layar konfirmasi dua langkah, dan trade batal bila isinya diubah;
  - item diidentifikasi lewat nomor seri unik; satu nomor seri hanya boleh ada di satu profil;
  - log setiap trade (id, kedua pemain, item, Cash, waktu);
  - rate limit dan batas nilai per hari.
- Solo tetap utama: trading opsional dan tidak dibutuhkan untuk progres.

### 16.4 Koleksi dan leaderboard
- Katalog koleksi menampilkan alat legendaris yang dimiliki pemain.
- **Valuasi koleksi** = jumlah nilai katalog setiap alat (nilai dasar per alat × pengali kelangkaan dari pasokan). Valuasi **tidak** diambil dari harga trade antar pemain, karena harga trade bisa dimanipulasi dengan trade palsu antar akun.
- Leaderboard "Koleksi dengan valuasi tertinggi" murni apresiasi untuk pemain loyal dan tidak memengaruhi gameplay.
