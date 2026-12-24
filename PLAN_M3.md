# PLAN — Milestone 3: Band istimewa, prestige, monetisasi

Status: **K1–K10 disetujui pemilik 25 Des 2026 (D47).** Gelombang A (D48) dan B (D49) selesai.

Cabang: `m3-prestige`, dibuat dari `m2-alpha` (K1).

Rujukan:
- ROADMAP M3
- GDD 6 (prestige), 8 (monetisasi), 16 (band istimewa dan koleksi)
- D13–D20 dan D26 (band, grade, nama final), D24–D25 (halaman depan plot)
- `art/blender/REPORT.md` di cabang `art-3d-blender` (model yang sudah jadi)

**Tujuan M3:** memberi alasan untuk terus bermain setelah Pro Studio, dan membuka pendapatan tanpa membuat game terasa pay-to-win.
Band langka datang → alatnya dibeli dan dipajang → pemain pindah ke kota baru dengan bonus permanen → pass dan paket Cash tersedia.

**Kenapa urutan ini:** model 3D untuk ke-17 band M3, alat khasnya, dan pedestal sudah selesai dibuat dan disetujui. Band istimewa bisa dibangun sekarang tanpa menunggu desain. Prestige butuh koleksi yang bertahan supaya kepindahan terasa berharga. Monetisasi butuh game yang dipublikasikan, jadi ditaruh terakhir.

---

## 1. Keputusan

| # | Usulan | Alasan |
|---|---|---|
| K1 | **M3 dibangun di cabang baru dari `m2-alpha`,** sementara playtest M2 berjalan di akun lain. `main` tetap menunggu hasil playtest. | Build tidak perlu berhenti. Perbaikan dari playtest masuk ke `m2-alpha`, lalu digabung ke cabang M3. |
| K2 | **Band istimewa punya jadwal sendiri,** terpisah dari antrean klien biasa. Setiap 8 menit bermain ada satu undian di server. | Pass Extra Client Slot dan Skip antrean membuat klien biasa datang lebih sering. Kalau band ikut antrean yang sama, pembelian Robux diam-diam menaikkan peluang band. Itu dilarang di D13 dan masuk aturan item acak berbayar Roblox. Jadwal terpisah menutup celah ini. |
| K3 | **Band pertama dijamin datang** ±10 menit setelah Practice Room dibuka. Sesudah itu acak. | Pemain harus tahu fitur ini ada. Jaminan ini gratis untuk semua pemain. |
| K4 | **Setiap band memakai kebutuhan alat satu jenis klien biasa,** dan hanya band yang bisa dilayani pemain yang diundi. | Tidak ada band langka yang datang lalu gagal karena alatnya belum ada. |
| K5 | **Panggung kedatangan dan mobil van ditunda ke M5.** Band berjalan dari stasiun seperti klien lain, dengan pengumuman, lampu sorot, dan label grade. | Panggung dan van belum punya desain. Momen datangnya tetap terasa tanpa keduanya. |
| K6 | **Prestige: pindah kota.** Syaratnya 4 studio, reputasi 1.500, dan 300 sesi. Yang hilang: studio, alat, kabel, staf, Cash, reputasi. Yang tetap: Brand Equity dan bonusnya, koleksi, pass, dan statistik. | GDD 6. Reputasi ikut kembali ke nol karena reputasi yang mengatur urutan membuka studio dan klien. |
| K7 | **Empat kota dengan urutan tetap:** Rock (awal), Jazz, Elektronik, Pop. Setelah itu bebas memilih. Tema berupa warna plot, langit, dan cahaya di layar pemain itu sendiri, tanpa aset baru. | Satu server berisi pemain dari kota berbeda, jadi jalan dan toko harus tetap sama. Dengan 4 kota, keempat band Legendary punya tempat. |
| K8 | **Klien dan alat baru per kota ditunda ke M5.** Di M3 setiap kota punya band Legendary sendiri, dan klien yang cocok dengan temanya datang dua kali lebih sering. (Mengubah GDD 6.) | Klien dan alat baru butuh desain, model, dan penyetelan untuk empat kota sekaligus. |
| K9 | **Pass:** 2x Cash, Auto-Patch, Extra Client Slot, VIP Skin. **Produk:** 3 paket Cash, Skip antrean, booster 30 menit. "Reset spesialisasi" tidak dibuat. | Mengganti gaya studio sudah murah dengan Cash (D43), jadi menjualnya terasa mengada-ada. |
| K10 | **Simpanan versi 5:** koleksi, pajangan, kota, Brand Equity, bonus, dan riwayat pembelian. Simpanan versi 4 tetap utuh. | Aturan proyek: skema punya `version` dan pindahannya dites. |

## 2. Lingkup

**Masuk**
- 17 band: 8 Rare, 4 Epic, 4 Legendary, 1 Mythical, dengan nama final D26.
- Toko alat band dengan Cash, nomor seri global, 6 pedestal dan 1 slot Mythical, katalog koleksi.
- Prestige 4 kota, Brand Equity, 5 cabang bonus.
- 4 pass dan 5 produk, dengan pemulihan pembelian.

**Tidak masuk**
- Trading, leaderboard, 23 band sisanya (M5).
- Pendapatan saat offline, lokalisasi, gamepad (M4).
- Skin alat dan kosmetik lain di luar VIP Skin. Belum ada desainnya.

## 3. Angka awal

Semua masuk config dan disetel dengan `tools/pace`. Pembanding: pemain cekatan menghasilkan ±220 Cash per menit dengan dua studio, ±400 dengan Band Room, dan ±2.660 dengan lima studio dan staf (D42–D44).

**Band**

| Grade | Muncul mulai | Rata-rata satu kali tiap | Bayaran sesi | Harga alat | Pasokan (D16) |
|---|---|---|---|---|---|
| Rare | studio 2 | ±25 menit | × 3 | 3.000 | 5.000 |
| Epic | studio 3 | ±90 menit | × 5 | 20.000 | 1.500 |
| Legendary | di kotanya | ±5 jam | × 8 | 120.000 | 500 |
| Mythical | setelah prestige pertama | ±20 jam | × 15 | 500.000 | 50 |

- Band menunggu 5 menit, bukan 2. Resepsionis tidak menerima atau menolaknya, supaya momen itu tetap milik pemain.
- Alat band hanya kosmetik (D13).
- Peluang per grade ditampilkan di panel info.

**Bonus Brand Equity** (5 tingkat per cabang)

| Cabang | Per tingkat |
|---|---|
| Bayaran | + 8%, juga untuk reputasi (D50) |
| Modal awal | + 1.500 Cash setelah pindah kota |
| Teknisi | Omar ikut pindah kota, tingkat 1 lalu naik |
| Harga alat | − 4% |
| Kedatangan klien | jeda antar klien − 5% |

Brand Equity yang didapat mengikuti pendapatan di kota itu, dengan akar kuadrat supaya menunggu lama tidak selalu lebih untung. Rumus dan harga tiap tingkat: D50.

## 4. Gelombang kerja

Setiap gelombang berakhir dengan tes, uji di Studio (desktop dan simulator iPhone 7), dan laporan.

### Gelombang A — Band istimewa datang
- `config/bands`: 17 band, anggota, model, grade, dan jenis klien dasarnya.
- `clients/Encore`: jadwal dan undian band. Murni dan dites, termasuk bahwa tidak ada masukan dari pembelian.
- Rombongan band berjalan, antre, bermain, dan membayar lewat jalur klien yang sudah ada.
- Pengumuman, lampu sorot, label grade (warna D17 dan teks), panel info peluang.
- **Hasil untuk pemilik:** band langka pertama datang ke studio Anda.
- **Selesai 25 Des 2026 (D48).**

### Gelombang B — Koleksi dan pajangan
- Selama band berkunjung, pemain boleh membeli satu alat khasnya dengan Cash. Nama, harga, dan sisa pasokan terlihat sebelum membeli.
- Nomor seri global: satu penghitung per alat, dinaikkan dengan `UpdateAsync`. Nomor diambil dulu, baru alat diberikan. Kalau server mati di tengah jalan, satu nomor terlewat, tetapi tidak pernah ada nomor ganda.
- Memajang di 6 pedestal dan slot Mythical, dengan pelat nomor seri yang terlihat pemain lain.
- Katalog koleksi dan valuasinya (GDD 16.4). Simpanan versi 5.
- **Selesai 25 Des 2026 (D49).** Pengukuran 6 plot penuh pajangan dipindah ke gelombang D, bersama uji versi Private.

### Gelombang C — Prestige
- Papan "Pindah kota" di lobi, dengan layar yang menulis jelas apa yang hilang dan apa yang tetap, dan konfirmasi dua langkah.
- Brand Equity, pohon bonus, dan tema kota per pemain.
- Pembukaan setelah pindah tanpa tutorial.
- `tools/pace` memainkan beberapa kota berturut-turut untuk menyetel syarat dan bonus.
- **Selesai 25 Des 2026 (D50).** Kota kedua selesai 25% lebih cepat daripada kota pertama.

### Gelombang D — Monetisasi
- `MonetizationService`: pass dicek ke Roblox setiap kali manfaatnya dipakai, bukan disimpan, supaya masa coba gratis berakhir dengan benar.
- Setiap pembelian produk dicatat dengan `PurchaseId` di simpanan pemain. Roblox diberi tahu "selesai" hanya setelah simpanan itu tersimpan. Pembelian yang sama tidak bisa dibayar dua kali.
- Toko Robux di HUD. Paket Cash juga ditawarkan saat Cash kurang untuk alat band.
- Tanpa id produk, tombolnya tersembunyi dan game berjalan seperti biasa.
- Peninjauan ulang kebijakan Roblox dan cek nama band dengan pencarian merek dagang resmi (D26).
- **Kode selesai 25 Des 2026 (D51).** Yang tersisa: uji tampilan di Studio, lalu pass dan produk dari pemilik (`PANDUAN_ROBUX.md`), pembelian sungguhan, nomor seri di DataStore sungguhan, 6 plot penuh pajangan, dan cek merek dagang.

## 5. Yang Anda (pemilik) lakukan

1. ~~Setujui atau ubah K1–K10.~~ Selesai.
2. Tidak ada lagi sampai gelombang D.
3. Di gelombang D: publikasikan game, lalu buat 4 pass dan 5 produk di Creator Hub, dengan `PANDUAN_ROBUX.md`. Harga Robux Anda yang tentukan.

## 6. Kriteria selesai (ROADMAP)

- Pembelian bekerja, tercatat, dan tidak bisa diduplikasi.
- Prestige tidak merusak data atau ekonomi.
- Tidak ada paywall di tutorial atau progres inti.
- Peluang band tidak berubah oleh pembelian Robux apa pun. Dites dengan semua pass dan produk aktif.
- Nomor seri unik dan tidak melebihi pasokan. Dites dengan beberapa server tiruan yang berebut nomor terakhir.
- Simpanan versi 4 pindah ke versi 5 tanpa kehilangan apa pun.

## 7. Risiko

| Risiko | Penanganan |
|---|---|
| Playtest M2 menemukan masalah besar di penyambungan kabel | M3 tidak mengubah sistem kabel, jadi perbaikannya bisa digabung tanpa membongkar M3. |
| Nomor seri tidak bisa diuji penuh di Studio, karena akses DataStore dimatikan | Logikanya diuji dengan penyimpanan tiruan. Uji sungguhan di versi Private pada gelombang D. |
| Pajangan dan efek memberatkan HP | Partikel dan lampu diatur config dan dimatikan di kualitas rendah. 6 plot penuh pajangan diukur di gelombang D. |
| Kebijakan Roblox berubah | Dicek 25 Des 2026: `paid-random-items`, `developer-products`, `passes`, `MarketplaceService`, `PolicyService`. Dicek ulang di gelombang D. |
| Pemain ragu pindah kota karena semua hilang | Layar konfirmasi menulis bonus yang didapat. Simulator harus menunjukkan kota kedua selesai jelas lebih cepat daripada kota pertama. |
