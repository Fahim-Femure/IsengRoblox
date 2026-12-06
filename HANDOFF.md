# HANDOFF — Studio Rental Tycoon (working title)

Dokumen ini untuk **Claude Code** yang akan melanjutkan proyek. Baca ini dulu, lalu `GDD.md` dan `ROADMAP.md`.

## 1. Konteks proyek
Pemilik proyek ingin membuat game Roblox yang menghasilkan Robux dari pemain, lalu dicairkan lewat DevEx. Setelah brainstorming, arah yang dipilih:

- **Genre:** tycoon solo-friendly (tidak bergantung pada pemain lain).
- **Konsep:** bisnis penyewaan studio band. Mulai dari 1 studio berisi 1 mic, berkembang ke gitar dan alat lain, lalu studio berikutnya.
- **Kompleksitas yang dipilih:** setiap sistem punya logika musik/audio yang nyata, misalnya penyambungan kabel dan alur sinyal.
- **Twist yang dipilih:** (1) klien dengan karakter dan permintaan, (3) spesialisasi studio, (6) prestige lewat cabang kota baru.
- Twist 2 (band klien jadi terkenal), 4 (rekaman/rilis), dan 5 (event/jadwal) **tidak dipilih** untuk fase awal; boleh menjadi ide fase live-ops.

Bahasa pemilik: Indonesia. Balas dan jelaskan dalam bahasa Indonesia, kecuali kode, nama identifier, dan komentar teknis (boleh Inggris).

## 2. Keputusan yang sudah diambil
| Keputusan | Nilai |
|---|---|
| Mode | Solo-first, multiplayer opsional |
| Inti game | Simulasi sinyal audio (sumber → kabel → pengolah → mixer → output) |
| Plot | Pribadi per pemain |
| Otoritas | Server-authoritative |
| Logika sinyal | Modul murni, dapat diuji tanpa Roblox |
| Konten musik | Band/lagu fiktif atau berlisensi jelas |
| Monetisasi | Game pass, dev products, kosmetik; tanpa item acak berbayar |

## 3. Yang BELUM diketahui (tanyakan ke pemilik di awal)
Jangan berasumsi. Tanyakan, lalu catat jawabannya di `DECISIONS.md`.
1. Kemampuan pemilik: sudah bisa Luau/Roblox Studio, atau dari nol?
2. Bekerja sendiri atau ada tim? Siapa yang mengerjakan aset 3D, UI, audio?
3. Target pasar: global umum atau 18+ AS (R15 only, rate DevEx lebih tinggi)?
4. Nama final game dan gaya visual.
5. Anggaran dan jadwal yang diharapkan.
6. OS dan editor yang dipakai pemilik (Studio hanya tersedia di Windows/macOS).

## 4. Fakta penting yang sudah diriset (cek ulang sebelum dipakai)
- Rate DevEx standar: 0.0038 USD per Earned Robux ($114 per 30.000). Rate 18+ AS terverifikasi: 0.0054, game harus memakai avatar R15 saja dan tidak boleh ada opsi R6. Sumber: dokumentasi Roblox (create.roblox.com/docs/production/monetization/developer-exchange dan .../18-plus-devex-rate).
- Roblox mendorong "novel games" lewat program Incubator dan Jumpstart (Jumpstart menerima aplikasi rolling per Juni 2026). Layak dipertimbangkan pemilik.
- Pesaing musik/tycoon di Roblox sudah ada (tycoon band berlantai, simulator label, singer-songwriter tycoon, Music Festival Tycoon dari Live Nation). Pembeda proyek ini: rental studio + simulasi sinyal. Cek ulang sebelum rilis.
- Pendapatan game baru biasanya kecil di awal. Pemilik sudah diberi tahu bahwa ini investasi jangka panjang, bukan penghasilan pasti. Jangan membuat janji penghasilan.

## 5. Aturan kerja untuk Claude Code
1. **Jangan mengarang API Roblox.** Cek dokumentasi resmi (create.roblox.com/docs) sebelum memakai service/fungsi yang tidak yakin. Jika tidak bisa memverifikasi, katakan.
2. **Toolchain yang disarankan** (verifikasi versi terbaru): Rojo untuk sinkronisasi file ke Studio, manajer toolchain (Rokit atau Aftman), StyLua untuk format, Selene untuk lint, dan framework tes Luau (mis. Jest-Lua atau TestEZ). Claude Code tidak bisa mengoperasikan GUI Studio; ia menulis file di repo, pemilik menyinkronkan lewat Rojo.
3. **Kerjakan kecil dan berurutan.** Satu milestone, satu cabang, commit kecil dengan pesan jelas. Jangan membangun semua sistem sekaligus.
4. **Tulis tes untuk logika murni** (`shared/signal`, ekonomi, kepuasan klien) sebelum atau bersama implementasi.
5. **Server-authoritative.** Semua harga, saldo, hasil sesi, dan validasi sambungan dihitung di server. Validasi semua RemoteEvent/RemoteFunction (tipe, rentang, kepemilikan, rate limit).
6. **Data dan balance di config**, bukan hardcode. Skema data punya `version` dan migrasi.
7. **Jangan menyimpan atau meminta kredensial/cookie Roblox.** Jika butuh akses akun, minta pemilik mengerjakannya sendiri.
8. **Konten:** jangan memakai nama band nyata, logo, atau musik berhak cipta.
9. **Hindari fitur di luar cakupan** (lihat GDD bagian 14) kecuali pemilik meminta.
10. **Dokumentasikan keputusan** di `DECISIONS.md` (tanggal, keputusan, alasan).
11. Jika spesifikasi di GDD ambigu atau bertentangan, tanyakan ke pemilik, jangan menebak.

## 6. Langkah pertama yang disarankan untuk Claude Code
1. Baca `GDD.md` dan `ROADMAP.md`.
2. Ajukan pertanyaan bagian 3 ke pemilik (maksimal satu putaran, ringkas).
3. Buat `DECISIONS.md` dan catat jawaban.
4. Buat `PLAN.md` implementasi rinci untuk **Milestone 0 (prototipe sinyal)** berdasarkan `ROADMAP.md`, termasuk daftar file, tes, dan kriteria selesai.
5. Inisialisasi proyek Rojo dan struktur folder (GDD bagian 12.2).
6. Implementasikan `shared/signal` beserta tes (belum perlu UI).
7. Laporkan hasil ke pemilik dengan ringkas sebelum lanjut ke UI/visual.

## 7. Definisi selesai (umum)
- Tes lulus dan lint bersih.
- Perubahan bisa disinkronkan ke Studio lewat Rojo tanpa error.
- Perilaku yang dapat diamati di Studio dijelaskan ke pemilik (apa yang harus dicoba).
- GDD/ROADMAP diperbarui jika ada perubahan desain.

## 8. Daftar dokumen
- `GDD.md` — desain game lengkap.
- `ROADMAP.md` — milestone dan kriteria penerimaan.
- `CLAUDE.md` — ringkasan aturan untuk sesi Claude Code.
- Akan dibuat oleh Claude Code: `PLAN.md`, `DECISIONS.md`, dan dokumen teknis lain sesuai kebutuhan.
