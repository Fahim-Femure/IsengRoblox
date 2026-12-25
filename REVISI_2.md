# REVISI 2 — permintaan pemilik, 25 Des 2026 (siang)

Dikerjakan saat pemilik tidak di laptop. Aturan sama dengan `REVISI_1.md`: **tanpa uji coba di Studio**, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta.

Tandai `[x]` begitu poinnya di-commit. Kalau pekerjaan terputus, lanjutkan dari poin pertama yang belum bertanda.

- [ ] 1. Uang tampil sebagai K, M, B, T, dan seterusnya, dan angkanya memang tumbuh sampai ke sana.
- [x] 2. Plot lebih luas; pemain menempatkan dan memindahkan studionya sendiri.
- [x] 3. Jumlah dan jenis studio tidak dibatasi; batasnya hanya luas plot.
- [x] 4. Studio meniru studio rekaman nyata: bentuk luar, atap, peredam di dinding dalam.
- [x] 5. Upgrade tidak lagi muncul tiba-tiba: ada proses pembangunan, tanpa kedip.
- [ ] 6. Colokan dan kabel realistis, dengan teks melayang saat kursor diarahkan.
- [ ] 7. Aura di pajangan, makin tinggi grade makin kuat.
- [ ] 8. NPC memotret band istimewa di sepanjang jalan sampai ke studio.
- [ ] 9. Ekonomi disetel ulang dengan `tools/pace`.
- [ ] 10. D54 di `DECISIONS.md`, HANDOFF, MAP, laporan penutup.

## Rancangan

**Studio sebagai barang (2, 3).** `data.studios[id]` mendapat `x`, `z`, `r` (tengah studio di plot, putaran per 90 derajat). Id studio pertama dari satu jenis sama dengan jenisnya (`garage_booth`), berikutnya `garage_booth_2`, dan seterusnya; `shared/studio/Studios` memetakan id ke jenisnya. Simpanan naik ke versi 6; studio lama mendapat tempat lamanya di plot baru.

**Tempat (2).** `shared/plot/Site`: aturan murni yang dipakai server dan klien. Studio harus di dalam plot, tidak di atas halaman depan, lobi, atau Green Room, berjarak dari studio lain, pintunya bebas, dan semua pintu tetap bisa dicapai dari jalan. Plot 260 × 88 menjadi 320 × 140.

**Alur bangun.** Tombol Build membuka daftar jenis studio; pilih, lalu geser hologramnya di plot, putar, dan bangun. Studio yang ada bisa dipindah atau dijual. Garage Booth pertama juga ditempatkan sendiri, sebagai langkah awal tutorial.

**Jalan klien.** Klien berjalan mengitari studio dengan `FloorRoute`, karena letak studio tidak lagi tetap.

**Tanpa kedip (5).** Plot dibangun per bagian dengan tanda tangan; hanya yang berubah dibangun ulang. Bagian baru dirakit di layar pemain (`client/world/Assemble`).
