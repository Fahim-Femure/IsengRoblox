# ROADMAP — Studio Rental Tycoon

Roadmap tingkat tinggi. `PLAN.md` rinci per milestone akan dibuat Claude Code. Estimasi waktu **bergantung pada kemampuan dan ukuran tim pemilik** (belum diketahui); durasi di bawah mengasumsikan 1 orang yang sudah cukup nyaman dengan Luau, paruh waktu. Sesuaikan setelah pertanyaan di `HANDOFF.md` bagian 3 dijawab.

Prinsip: **validasi dulu bagian paling berisiko** (apakah menyambung sinyal itu menyenangkan), baru bangun sisanya.

---

## Milestone 0 — Prototipe sinyal (± 2–3 minggu)
**Tujuan:** menjawab "apakah menyambungkan sinyal itu menyenangkan dan mudah dipahami?"

Lingkup:
- Proyek Rojo + toolchain (format, lint, tes).
- `shared/signal`: model Device/Port/Cable/Connection, aturan sambungan (GDD 3.3), `pathScore` (GDD 3.4), kode penyebab kegagalan.
- Config awal: 1 mic, 1 gitar, 1 amp, 1 mixer 4ch, kabel XLR/TS (basic dan premium).
- Satu ruangan di Studio dengan UI penyambungan sederhana (sentuh port → sentuh port).
- Satu klien dummy dan indikator kualitas sinyal.

Kriteria penerimaan:
- Tes unit untuk semua aturan sambungan dan perhitungan skor lulus.
- Pemain baru (uji ke 3–5 orang) bisa menyelesaikan sambungan pertama tanpa penjelasan lisan dalam < 2 menit.
- Pemilik menilai: "sambungan terasa memuaskan, bukan pekerjaan."

Keputusan setelah M0: lanjut, sederhanakan sistem, atau ubah arah.

---

## Milestone 1 — Vertical slice (± 4–6 minggu)
**Tujuan:** satu alur lengkap dari awal sampai uang masuk.

Lingkup:
- Plot pribadi, 1 studio (Garage Booth → Practice Room).
- `ClientService`: 3 archetype (Solo Acoustic, Podcast Duo, Garage Duo; D11), antrean, kebutuhan, kepuasan (GDD 4.2).
- `EconomyService`: cash, payout, biaya item dengan growth (GDD 7).
- Toko item, pembelian, penempatan alat bebas di studio (D36).
- Music Store: gedung toko bersama dengan section per jenis barang, gambar barang, dan tombol teleport (D36, dibangun di D37).
- Tutorial 5 menit pertama.
- `SaveService`: simpan/muat dengan versi skema.
- HUD dan panel klien.
- Telemetri dasar (tutorial selesai, waktu ke pembelian pertama, titik berhenti).

Kriteria penerimaan:
- Pemain baru memainkan 15 menit tanpa bantuan dan paham tujuannya.
- Data tersimpan dan dimuat benar setelah keluar-masuk (termasuk kasus gagal simpan).
- Semua remote tervalidasi (tes manual dan otomatis untuk input aneh).
- Tidak ada duplikasi uang lewat eksploitasi sederhana.

---

## Milestone 2 — Alpha (± 6–8 minggu)
Rencana rinci: `PLAN_M2.md` (disetujui, D38). Gelombang A (D39), B (D42), C (D43), dan D (D44), staf lobi (D40), dan quest (D41) selesai.

**Tujuan:** isi konten dan sistem pembeda.

Lingkup:
- Studio 2–5 dan tahap studio (GDD 5.2).
- Spesialisasi (Rock, Akustik/Jazz, Elektronik, Podcast) dan biaya ganti.
- Semua archetype klien (GDD 4.1), termasuk Punk Trio (dipindah dari M1, D11).
- Mixer 8/16ch, interface, monitor, power strip, patch panel.
- Otomatisasi: teknisi/auto-patch (sebagai upgrade dalam game, belum dijual).
- Mode bantuan penyambungan.
- Quest harian/mingguan sederhana.
- Balancing awal berbasis data telemetri.

Kriteria penerimaan:
- Pemain dapat mencapai studio 5 dalam rentang waktu sasaran (tentukan dari playtest; belum ada angka resmi).
- Setiap spesialisasi terasa berbeda dan layak dipilih.
- Retensi playtest internal diukur (D1) dan menjadi baseline.

---

## Milestone 3 — Prestige dan monetisasi (± 4–6 minggu)
Rencana rinci: `PLAN_M3.md` (disetujui, D47). Gelombang A (D48), B (D49), dan C (D50) selesai; kode gelombang D siap (D51) dan menunggu pass serta produk dari pemilik.

**Tujuan:** menyelesaikan loop jangka panjang dan pendapatan.

Lingkup:
- Prestige "Cabang Kota Baru", Brand Equity, pohon bonus (GDD 6).
- Minimal 2 kota bertema.
- Game pass (2x Cash, Auto-Patch Technician, Extra Client Slot, VIP Skin) dan dev products (GDD 8).
- Kosmetik awal.
- Band istimewa (NPC langka) gelombang pertama: Mythical 1, Legendary 4, Epic 4, Rare 8 (GDD 16.0). Toko alat dengan Cash + tawaran paket Cash, nomor seri global, pajangan di luar studio, katalog koleksi (GDD 16.1, 16.2, 16.4).
- Validasi pembelian di server, pemulihan pembelian, penanganan kegagalan.
- Peninjauan kepatuhan kebijakan Roblox untuk monetisasi.

Kriteria penerimaan:
- Pembelian bekerja, tercatat, dan tidak bisa diduplikasi.
- Prestige tidak merusak data atau ekonomi (tes migrasi dan edge case).
- Tidak ada paywall yang memblokir tutorial atau progres inti.
- Peluang band legendaris tidak terpengaruh oleh pembelian Robux apa pun, termasuk Skip antrean (dites).
- Nomor seri alat legendaris unik dan tidak bisa melebihi pasokan (dites).

---

## Milestone 4 — Beta tertutup (± 3–4 minggu)
**Tujuan:** uji dengan pemain nyata dan perbaiki.

Lingkup:
- Playtest dengan 20–50 orang (kelompok kecil, bertahap).
- Perbaikan UX (khususnya penyambungan di mobile).
- Optimasi performa (jumlah Instance, memori, perangkat rendah).
- Lokalisasi awal (Indonesia).
- Aksesibilitas (kode warna + bentuk, ukuran teks).
- Persiapan halaman game: ikon, thumbnail, deskripsi, tag genre.

Kriteria penerimaan:
- Target retensi dan tingkat penyelesaian tutorial ditetapkan dari data beta, lalu dipenuhi atau direvisi dengan alasan.
- Tidak ada bug kritis (kehilangan data, duplikasi uang, crash).

---

## Milestone 5 — Rilis dan live-ops (berkelanjutan)
- Rilis publik, pantau metrik harian.
- Pembaruan berkala: alat baru, klien baru, kota baru, event musiman.
- Opsional: melamar Roblox Jumpstart, fitur kunjungi studio pemain lain, leaderboard (sudah ada sejak D71: "Koleksi dengan valuasi tertinggi", GDD 16.4, dan sesi mingguan).
- Gelombang band istimewa berikutnya: Epic 6 selesai (D75), 17 band yang lama dibuat ulang dengan gaya yang sama (D76); tinggal Rare 17 (GDD 16.0), dirilis bertahap sebagai konten live-ops.
- Trading dan jual beli antar pemain dengan Cash (GDD 16.3). **Dikodekan di `m5-trading` (D68)** dengan keempat syarat di bawah, belum dicoba dengan dua pemain sungguhan. Syarat sebelum rilis:
  - kelayakan dicek lewat `PolicyService` `IsPaidItemTradingAllowed`;
  - transfer atomik dengan session lock;
  - tes otomatis untuk duplikasi (disconnect di tengah trade, trade ganda bersamaan, serial ganda);
  - log trade dan rate limit.
- Evaluasi DevEx: syarat akun, rate, dan pencairan.

---

## Backlog ide (di luar rencana awal)
- Band klien yang menjadi terkenal (twist 2).
- Rekaman dan rilis lagu (twist 4).
- Event dan jadwal khusus (twist 5).
- Simulasi gangguan lanjutan: dengung, feedback, clipping, akustik ruangan.
- Offline earnings dengan batas.
- Dukungan gamepad.
- Item kolaborasi merek (hanya dengan izin dan lisensi jelas).

## Ringkasan ketergantungan
M0 → M1 → M2 → M3 → M4 → M5. M0 adalah gerbang: jika sistem sinyal tidak menyenangkan, hentikan dan rancang ulang sebelum lanjut.
