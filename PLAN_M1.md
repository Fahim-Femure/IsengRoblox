# PLAN — Milestone 1: Vertical slice (draf)

Status: **draf, 2026-12-09; keputusan K1–K7 disetujui (D27).** Kode M1 baru dimulai setelah gerbang M0 lulus (playtest `PLAYTEST_M0.md` dan keputusannya di `DECISIONS.md`). Setelah lulus, file ini menggantikan `PLAN.md` sebagai rencana milestone aktif.

Cabang: `m1-vertical-slice`, dibuat dari `main` setelah `m0-signal-prototype` digabung.

Rujukan:
- ROADMAP M1
- GDD 2 (loop), 4 (klien), 5.2 (studio), 7 (ekonomi), 12 (arsitektur)
- MAP §7 dan D24–D25 (plot melebar)
- ART §7.1–7.2 dan D10–D12 (aset M1)
- D11 (archetype M1)

**Tujuan M1:** satu alur lengkap dari awal sampai uang masuk.
Klien datang → pemain menyiapkan studio → sesi berjalan → dibayar → beli alat → layani klien yang lebih besar → buka Practice Room.

---

## 1. Keputusan yang diusulkan (dicatat sebagai keputusan baru setelah pemilik setuju)

| # | Usulan | Alasan |
|---|---|---|
| K1 | **Kabel dibeli per jenis, lalu jumlahnya tak terbatas.** Membeli "XLR Premium" sekali membukanya untuk semua sambungan. | Menghitung stok kabel menambah urusan administrasi (pilar 2). Uang tetap habis untuk naik kualitas. |
| K2 | **Daya** mengikuti hasil playtest M0 (pertanyaan Q5). Default kalau Q5 ≥ 4: daya tersambung otomatis saat alat dipasang di slot. | D3 |
| K3 | *(Diganti D36: alat ditaruh bebas.)* **Alat dipasang di slot rak yang tetap per studio** (GDD 5.1). Tap slot kosong → pilih alat dari inventaris. Tidak ada penempatan bebas. | Ramah HP, mudah divalidasi server, cocok dengan kit modular. |
| K4 | **Save memakai ProfileStore** (loleris, Wally `lm-loleris/profilestore` 1.0.3). Satu file modul di-vendor ke `src/server/vendor/`, dengan versi dan lisensi dicatat. Lisensinya dicek dulu sebelum di-vendor. | Session locking, sudah dipakai luas, punya `store.Mock` untuk uji. Commit terakhir Jul 2025: dipantau, ada rencana cadangan (§7). |
| K5 | **Telemetri memakai `AnalyticsService`**: `LogOnboardingFunnelStepEvent` untuk tutorial, `LogEconomyEvent` untuk Cash, `LogCustomEvent` untuk titik berhenti. Ditambah log `[Playtest]` di Output untuk uji lokal. | API resmi, dicek 2026-12-09. Metode lama `Fire*` sudah deprecated. |
| K6 | **Peta M1 = greybox plot D25 tahap 1–2 saja** (lahan 80 → 116: lobi, toko, S1, S2, halaman depan, promenade), 6 plot per server, dari blok polos. Tahap 3–5 hanya berupa lahan cadangan berpagar. | Sesuai lingkup M1 (Garage Booth → Practice Room). Ukuran tahap berikutnya sudah dicadangkan D25. |
| K7 | **Satu sesi = 45 detik** (config; 20 detik sejak D36), dimulai dengan tombol "Start session" setelah klien masuk studio. Klien yang tidak bisa dilayani boleh ditolak tanpa penalti di M1. | Loop menit-ke-menit GDD 2 (30–120 dtk). Pembelian pertama harus terjadi dalam 30–60 dtk (GDD 7.3). |

## 2. Lingkup

**Masuk:**
- Plot pribadi greybox (K6).
- Studio S1 Garage Booth dan S2 Practice Room (beli dengan Cash).
- Toko alat dan kabel; inventaris; pasang alat di slot (K3).
- Penyambungan memakai sistem M0, per studio.
- 3 archetype: Solo Acoustic, Podcast Duo, Garage Duo (D11).
- Antrean klien, terima/tolak, sesi, kepuasan (GDD 4.2), bayaran dan reputasi.
- HUD (Cash, reputasi), panel klien, panel toko.
- Tutorial 5 menit.
- Save/load dengan versi skema dan migrasi.
- Telemetri dasar.

**Tidak masuk:**
- Studio 3–5, spesialisasi, prestige, band istimewa, monetisasi Robux, trading.
- Model 3D final (greybox saja). Audio boleh berupa placeholder.

## 3. Langkah kerja

### Langkah 1 — Persiapan
- Gabung `m0-signal-prototype` ke `main`, lalu buat cabang `m1-vertical-slice`.
- Vendor ProfileStore (K4): cek lisensi, catat versi/commit di `src/server/vendor/README.md`.
- Pecah `PLAN.md` M0 ke arsip `docs/plan-m0.md`, lalu jadikan file ini `PLAN.md`.

### Langkah 2 — Config (data, bukan kode)
`src/shared/config/`:
- `archetypes.luau`: 3 archetype, berisi alat wajib (defId + bobot), target skor sinyal, basePay, durasi sesi, reputasi minimum.
- `economy.luau`: harga awal (GDD 7.3), `growth` per jenis item, rentang `satisfactionMult` 0.5–1.5, ambang kepuasan 0.60/0.85, perubahan reputasi.
- `studios.luau`: S1 dan S2 (harga, ukuran D25, daftar slot rak: jenis slot + posisi lokal).
- `shop.luau`: daftar item yang dijual (alat M0 + mixer 2ch, gitar akustik, speaker; kabel per jenis; dekorasi dasar), dengan syarat buka (reputasi atau studio).
- `decor.luau`: poin kenyamanan per dekorasi untuk `environmentFit`.
- `tutorial.luau`: urutan langkah tutorial.
- `plot.luau`: zona tahap 1–2 dari D25.

Tes: setiap config valid (id unik, referensi ke `devices`/`cables` ada, angka dalam rentang). Sama seperti tes `Catalog`.

### Langkah 3 — Logika murni + tes Lune (`src/shared/`)
| Modul | Isi | Tes utama |
|---|---|---|
| `economy/Economy.luau` | `itemCost(baseCost, growth, n)`, `payout(archetype, satisfaction, mods)`, `canAfford` | angka hitung tangan; batas 0.5–1.5; tidak pernah negatif/NaN |
| `clients/Satisfaction.luau` | `signalFit`, `equipmentFit`, `environmentFit`, `satisfaction`, kategori (bonus/normal/potong) | tiap ambang 0.60/0.85; alat kurang → tidak bisa dilayani |
| `clients/Queue.luau` | antrean dengan waktu tiba berbasis `now` yang di-inject; pilih archetype dari reputasi; terima/tolak/kedaluwarsa | deterministik dengan seed; tidak ada klien di luar syarat reputasi |
| `clients/Session.luau` | mesin status: `waiting → seated → playing → done/left`; transisi ilegal ditolak | semua transisi; selesai tepat sekali (anti bayar ganda) |
| `studio/Inventory.luau` | punya/pasang/lepas alat; slot cocok jenis; satu alat satu slot | pasang ganda ditolak; lepas mengembalikan ke inventaris |
| `save/Schema.luau` | template data v1 + `migrate(data)` dari versi lama ke terbaru | data kosong → template; data v0 palsu → v1; field asing dibuang; angka rusak (NaN/negatif) dinormalisasi |
| `tutorial/Tutorial.luau` | langkah aktif dari state pemain | urutan; lewati jika sudah selesai |

Signal M0 (`src/shared/signal`) dipakai ulang tanpa diubah. Graf dibuat per studio dari alat yang terpasang.

### Langkah 4 — Server (`src/server/services/`)
Setiap service mengikuti pola M0: modul + `init`/`start`, remote dari satu daftar, validasi `Guard` + `RateLimit` + kepemilikan plot.
- `SaveService`: ProfileStore, session lock, `Reconcile`, migrasi `Schema`, simpan saat keluar dan auto-save. Data dipegang di memori server.
- `PlotService`: alokasi plot (6 slot), bangun greybox tahap 1–2, buka S2 saat dibeli, spawn pemilik.
- `EconomyService`: satu-satunya yang mengubah Cash dan reputasi. Mencatat `LogEconomyEvent`.
- `ShopService`: beli item (harga dari config server, saldo dicek server), pasang/lepas di slot.
- `StudioService`: pengganti `SignalService` M0, satu graf per studio milik pemain, aturan sambungan sama.
- `ClientService`: antrean, NPC klien (rig R15 standar), terima/tolak, sesi, hitung kepuasan dan bayaran lewat `EconomyService`.
- `TutorialService`: langkah tutorial, `LogOnboardingFunnelStepEvent`.
- `TelemetryService`: titik berhenti (`LogCustomEvent`), plus log `[Playtest]`.

### Langkah 5 — Klien (`src/client/controllers/`)
- `HudController`: Cash (angka naik bertahap), reputasi, tombol antrean/toko.
- `ClientPanelController`: kartu klien (kebutuhan, perkiraan bayaran, terima/tolak), tombol "Start session", hasil sesi.
- `ShopController`: daftar item per kategori, harga, tombol beli. Status berasal dari server.
- `PlacementController`: tap slot → pilih alat dari inventaris.
- `WiringController`: dari M0, dipakai per studio. Rack view mengikuti studio aktif.
- `TutorialController`: sorotan dan teks langkah.
- Semua UI memakai Scale + constraint dan target sentuh ≥ 44 px, dan diuji di Device Emulator HP.

### Langkah 6 — Keamanan dan tes input aneh
- Tes Lune untuk `Guard` dan semua validator payload: `nil`, NaN, `math.huge`, string panjang, tabel aneh, id milik pemain lain.
- Cek manual di Studio: spam remote beli/mulai sesi/terima klien; beli tanpa saldo; pasang di slot studio orang lain; mulai sesi dua kali; keluar saat sesi berjalan. Tidak boleh ada duplikasi Cash.
- `roblox-reviewer` (read-only) untuk audit remote dan DataStore sebelum gerbang M1.

### Langkah 7 — Uji Studio dan playtest
- Sesi utama menguji alur lengkap di Studio (seperti M0), termasuk keluar-masuk untuk cek save, dan mensimulasikan gagal simpan dengan `store.Mock`.
- Playtest 15 menit tanpa bantuan ke 3–5 orang, dengan lembar uji baru (`PLAYTEST_M1.md`).

## Status gelombang A (2026-12-09)
- Selesai di cabang `m1-vertical-slice` (dari `m0-signal-prototype` + `main`): langkah 2–3, logika murni tanpa UI.
- **Config:** `archetypes`, `economy`, `studios`, `shop`, `decor`, `tutorial`, `plot`. Device baru di katalog sinyal: `guitar_acoustic` dan `mixer_2ch` (input Mic + Hi-Z).
- **Modul:** `economy/Economy`, `clients/Satisfaction`, `clients/Queue`, `clients/Session`, `studio/Inventory`, `save/Schema`, `tutorial/Tutorial`.
- **Tes:** 102 lulus. Uji mutasi (sengaja merusak penjaga NaN dan aturan "selesai sekali") membuat 5 tes gagal, jadi tes benar-benar menangkap kesalahan.
  - `Config.spec` mencocokkan semua config satu sama lain (referensi, harga studio, slot starter kit, lahan per tahap D25).
  - `M1Flow.spec` membuktikan klien tutorial (Solo Acoustic) bisa dilayani dengan starter kit + gitar akustik, sesinya tidak jatuh ke tier "poor", dan bayarannya ≥ basePay.
- **Penyesuaian terhadap rencana:**
  - Langkah tutorial "wire_up" selesai saat semua alat klien sampai ke speaker (`ready`), bukan saat jumlah kabel tertentu. Dengan begitu tutorial tetap benar apa pun hasil K2 (daya otomatis atau manual).
  - Vendoring ProfileStore (langkah 1) pindah ke gelombang B, karena butuh unduhan dan izin pemilik.
  - `PLAN.md` M0 belum diarsipkan, menunggu gerbang M0.
- Lint, format, dan `rojo build` bersih.

## Status gelombang B (2026-12-09)
- **Logika murni `shared/game/Actions`:** price/buy (harga naik per salinan, unlock kabel dan studio sekali, urutan tahap studio, kunci reputasi), place/unplace (kabel ikut dilepas), connect/disconnect (disimpan), buildGraph (membuang kabel tersimpan yang tidak valid; daya otomatis bila `economy.autoPower`), dan comfort. Ada 16 tes baru; total 118 tes lulus.
- **Server:**
  - `SaveService` memakai ProfileStore dengan session lock, migrasi `Schema`, dan menolak data dari versi yang lebih baru.
  - `EconomyService` mengirim snapshot pemain dan mencatat `LogEconomyEvent`.
  - `PlotService` + `lib/PlotBuilder` membangun greybox D25: 6 plot (3 utara, 3 selatan), lahan per tahap, zona, studio tanpa atap dengan dinding depan rendah, slot rak, dan lahan "FOR SALE".
  - `StudioService` menggantikan `SignalService` M0 dan bekerja per studio.
  - `ShopService` menangani beli, pasang, dan lepas.
  - Semua remote dibuat dari satu daftar (`lib/Net`) dan divalidasi dengan `Guard`, rate limit, dan cek jarak.
- **Klien:**
  - `StateController` menerima snapshot pemain.
  - `ShopController` dan `PlacementController` memakai panel bersama `Panel`.
  - `WiringController` bekerja per studio, dan tap pada slot atau alat diteruskan ke penempatan.
  - HUD dapat tombol Shop dan dompet (Cash dan Rep).
- **Penyesuaian rencana:**
  - Panel Toko dan Penempatan dipindah ke gelombang B, supaya alur beli → pasang → sambung bisa diuji.
  - K2 disiapkan sebagai `economy.autoPower` (default `false`, manual), menunggu Q5 dari playtest M0.
  - Konfigurasi `m0Room`, `RoomBuilder`, dan `SignalService` dihapus.
- **Diuji di Studio (Play solo):**
  - server boot tanpa error;
  - plot dan Garage Booth tampil;
  - beli Acoustic Guitar: Cash 150 → 50, harga berikutnya 125, event analytics terkirim;
  - pasang di slot ("Placed!");
  - sambung mic → mixer → speaker + daya ("Connected!", Signal 37 = jalur mic lengkap);
  - colokan yang tidak cocok ditolak dengan pesan.
  - Kamera Rack view didekatkan setelah uji pertama, karena port terlalu kecil.
- **Belum diverifikasi:**
  - Penyimpanan asli. Studio memakai mock ProfileStore karena place belum di-publish dan akses API belum diaktifkan. Uji keluar-masuk dilakukan setelah publish privat.
  - Pembelian Practice Room dan pembangunan ulang lahan tahap 2.
  - Tampilan HP.
  - Uji spam remote.

## Status gelombang C (2026-12-09)
- **Logika murni:** `Actions.settle` (kepuasan GDD 4.2 → bayaran 0.5–1.5×, reputasi bonus/normal/poor tidak pernah di bawah 0, statistik) dan `Actions.placedDefs`. `Schema` mendapat `stats.accepted`. Config `npcs.luau` berisi 15 NPC M1 dari roster D28. Total 122 tes lulus.
- **Server:**
  - `ClientService`: antrean per pemain (detik 1 dan seterusnya), NPC R15 dari `HumanoidDescription` (warna kulit/atasan/bawahan), terima/tolak, satu sesi aktif, sesi 45 detik, bayaran saat selesai, `LogEconomyEvent` (source).
  - Klien tutorial dipaksa Solo Acoustic dan tidak pergi selama tutorial.
  - `TutorialService`: langkah dihitung dari state; `ack` lewat remote; `LogOnboardingFunnelStepEvent` per langkah selesai.
  - `TelemetryService`: waktu ke pembelian pertama (`LogCustomEvent`), lama sesi, dan langkah tutorial saat keluar.
  - HUD dan hint mengikuti kebutuhan klien yang aktif (`StudioService.setRequirementProvider`).
- **Klien:** `ClientPanelController` (tombol Clients (n), daftar Accept/Decline, banner klien aktif dengan Start session dan hitung mundur, hasil sesi) dan `TutorialController` (banner langkah dengan tombol OK).
- **Uji Studio:** lihat status gelombang D.
- **Catatan:** wajah NPC masih wajah bawaan Roblox; decal wajah orisinal (D28) menyusul sebagai aset.

## Status gelombang D (2026-12-24)
Audit dikerjakan sesi utama dengan daftar periksa `roblox-security`; agen `roblox-reviewer` tidak dijalankan.

- **Temuan audit yang diperbaiki:**
  - Dua Accept bersamaan bisa menerima dua klien, karena pembuatan rig NPC menunggu (yield) sebelum status "sibuk" terisi.
  - Saat sesi save diambil alih server lain, pembersihan tidak jalan: NPC dan state pemain tertinggal di server.
  - Data dari versi lebih baru ditolak tanpa melepas session lock.
  - Pemain bisa buntu permanen: membeli barang lain sebelum gitar membuat Cash < 100 tanpa sumber pemasukan (terjadi nyata di Studio). Aturannya di D29.
  - Keluar di tengah klien pertama membuat tutorial meloncat ke langkah kabel tanpa klien.
  - API `CreateHumanoidModelFromDescription` diganti versi `...Async` (dokumentasi Roblox: versi lama sudah digantikan).
- **Tes baru:** `Security.spec` (Guard, rate limit, 20 × 400 aksi acak: Cash selalu = awal + pendapatan − belanja, barang tidak hilang atau berganda). Total 131 tes lulus.
- **Diuji di Studio (Play solo, 1 pemain):**
  - Tutorial 1–6 sampai tamat; NPC muncul dan pergi; Start session → bayaran (52 Cash, Rep +1) dan jalur "poor" (20 Cash).
  - Spam remote dari klien: sekitar 3.300 permintaan sampah tidak mengubah apa pun; 200 pembelian beruntun hanya berhasil satu; dua Accept bersamaan menghasilkan satu klien dan satu `BUSY`.
  - Practice Room: beli dua kali hanya terpotong sekali, lahan tahap 2 terbangun, alat bisa dipasang, Rack view pindah ke ruang itu. Diuji dengan modal dan syarat reputasi yang diubah sementara.
- **Perbaikan tampilan dari uji itu:** kamera Rack view dinaikkan (gitar menutupi colokan daya), banner tidak lagi menimpa kartu klien, daftar pemain bawaan disembunyikan karena menutupi dompet, toko diurutkan dari yang bisa dibeli, panel tidak berkedip saat diperbarui, pesan reputasi memakai perubahan sebenarnya.
- **Belum diverifikasi:**
  - Penyimpanan asli (keluar-masuk) dan kasus gagal simpan. *(Keluar-masuk sudah lulus kemudian, lihat di bawah.)*
  - Perbaikan session lock hanya diperiksa lewat kode, karena butuh DataStore asli dan dua server.
  - Lebih dari satu pemain dalam satu server, dan tampilan HP.
  - Playtest 15 menit ke 3–5 orang (`PLAYTEST_M1.md`), yang sekaligus menjawab gerbang M0.

## Status pemasangan model 3D (2026-12-24, D31)
- `lib/AssetLibrary` mengambil salinan dari folder `Assets` dan memasang warna neon dari config `assetTints` (dibuat otomatis dari data Blender).
- `lib/PlotBuilder` memakai model untuk lahan, lobi, toko, studio, alat, meja rak, dekorasi, dan pajangan kosong. Lahan dan dinding hanya dibangun ulang saat tahap plot berubah; pasang dan lepas alat hanya membangun ulang isi studio.
- **Diuji di Studio (Play solo):** tutorial 1–6 sampai bayaran (52 Cash, Rep +1) dengan model 3D; semua jenis alat dan dekorasi M1 di Practice Room; papan DIJUAL dan hologram di tahap 1. Total 133 tes lulus.
- **NPC hidup (`NpcController`):** masuk lewat pintu, diam, ikut bermain selama sesi, lalu keluar. Gerakannya dihitung di klien; server hanya memberi tanda `Playing` dan `Leaving`.
- **Tampilan HP** (Device Simulator, iPhone XR mendatar): banner bersusun dan tidak menimpa, kontrol sentuh disembunyikan di Rack view, tombol kabel disembunyikan di Free view supaya tidak tertindih tombol lompat, kamera rak sedikit didongakkan di layar pendek, panel toko lebih tinggi.
- **Dua pemain dalam satu server:** plot sisi utara dan selatan bermain bersamaan sampai dibayar; satu pemain keluar, yang lain tetap lanjut tanpa error.
- **Penyimpanan asli (24 Des 2026, DataStore sungguhan di Studio, nama store khusus uji):**
  - Keluar lalu masuk lagi: cash, reputasi, 5 alat beserta slotnya, 5 kabel, skor sinyal, dan status tutorial kembali sama persis.
  - Data dari versi lebih baru: pemain dikeluarkan dengan pesan, datanya tidak berubah, dan bisa langsung dibuka lagi di sesi berikutnya.
  - Store asli `PlayerData_v1` memuat pemain baru tanpa error.
- **Gagal simpan (24 Des 2026, D33):** `tests/SaveFailure.spec` menjalankan `SaveService` dan ProfileStore asli di atas DataStore palsu yang bisa dimatikan.
  - Ditemukan dan diperbaiki: pemain yang keluar saat DataStore mati, lalu masuk lagi ke server yang sama, memuat data lama dan simpanan terakhirnya dibuang.
  - Simpan yang gagal di tengah permainan dicoba lagi tiap 30 detik, dan pemain diberi tahu saat memuat atau menyimpan gagal dan saat pulih.
  - Dua server memperebutkan pemain yang sama: server kedua mendapat data terbaru, server pertama melepas pemainnya.
- **Tutorial sampai dibayar dengan klik asli** di HUD baru (toko, pasang alat, terima klien, lima kabel, Start session).
- **Practice Room di HP:** semua colokan di kedua studio bebas dari HUD di Galaxy S22 Ultra dan iPhone 7 (simulator).
- **Uji main oleh pemilik (24 Des 2026, D34):** kabel gagal disambung dan tampilan terasa seperti kamera terbang. Keduanya diperbaiki: main sebagai karakter, kabel ditarik, klik lama dan meleset diterima.
- **Awal permainan baru (24 Des 2026, D35):** pilih plot → modal 400 Cash → beli dan pasang 5 alat → klien pertama. Starter kit dihapus. Lobi dan toko dibangun di tahap 2, kabel berbentuk tabung dengan kepala colokan, dan Alt membuka mode kursor saat zoom penuh. Total 157 tes lulus.
- **Masukan kedua pemilik (24 Des 2026, D36):** sesi 20 detik, klien berjalan dari stasiun dan mengantre, alat ditaruh bebas dan bisa diputar (simpanan versi 3), Practice Room dibangun di lahannya, serta kota dengan pohon dan gedung. Total 196 tes lulus.
- **Music Store (24 Des 2026, D37):** gedung toko bersama dengan 7 section menggantikan daftar Shop dan toko kecil di plot. Pemain ke sana lewat teleport atau jalan kaki, dan membeli lewat kartu barang atau panel section. `ShopController` diganti `StoreController`; aturan toko ada di `shared/store/Store` dan `config/store`. Total 205 tes lulus.
- **Dua pemain (24 Des 2026):** diuji di server lokal Studio, termasuk rebutan plot, belanja bersamaan, satu pemain keluar, dan 360 panggilan remote dengan isi aneh. Tidak ada error di server dan Cash tidak berubah (D37).
- **Belum diverifikasi:** gangguan DataStore sungguhan di server Roblox, kelancaran di HP sungguhan, dan lebih dari dua pemain.
- **Belum dilakukan:** playtest dengan 3–5 orang (`PLAYTEST_M1.md`), yaitu gerbang M0 dan M1.
- **Belum dibuat:** pajangan band istimewa, isi studio S3–S5.

## 4. Urutan dan laporan
| Gelombang | Langkah | Hasil yang dilaporkan ke pemilik |
|---|---|---|
| A | 1–3 | logika + tes lulus (tanpa UI) |
| B | 4 (Save, Plot, Economy, Shop, Studio) | bisa beli alat, pasang, sambung, dan data tersimpan |
| C | 4 (Client, Tutorial, Telemetry) + 5 | alur lengkap bisa dimainkan |
| D | 6–7 | audit keamanan, uji Studio, playtest |

## 5. Kriteria selesai M1 (ROADMAP)
- Pemain baru bermain 15 menit tanpa bantuan dan paham tujuannya.
- Data tersimpan dan dimuat benar setelah keluar-masuk, termasuk kasus gagal simpan.
- Semua remote tervalidasi (tes otomatis untuk input aneh + uji manual).
- Tidak ada duplikasi Cash lewat eksploitasi sederhana.
- Tes Lune lulus, lint dan format bersih, `rojo build` bersih.
- Pembelian pertama terjadi dalam 30–60 detik (dari log telemetri), atau angka ekonominya disetel ulang dengan alasan.

## 6. Yang Anda (pemilik) lakukan
- Menyetujui keputusan K1–K7 (atau mengubahnya).
- Menjalankan playtest M0 lebih dulu (gerbang).
- Uji tampilan HP dan playtest 15 menit di akhir M1.
- Opsional: menyerahkan audio placeholder (suara klik, kasir, musik latihan) yang berlisensi jelas.

## 7. Risiko
| Risiko | Mitigasi |
|---|---|
| ProfileStore tidak dirawat lagi | Dibungkus `SaveService`, jadi bisa diganti DataStore + lock buatan sendiri tanpa mengubah service lain. |
| Batas waktu BindToClose belum terverifikasi | Simpan berkala dan saat keluar. ProfileStore menangani shutdown (retry 8 dtk). Diuji di Studio. |
| Kamera dan UI padat di HP | Rack view per studio, panel bisa dilipat, uji Device Emulator di setiap gelombang. |
| Lingkup M1 besar untuk satu milestone | Gelombang A–D dengan laporan per gelombang. Fitur di luar §2 ditolak. |
