# PANDUAN ROBUX — pass dan produk (M3 gelombang D)

Untuk pemilik. Kodenya sudah siap; selama id di `src/shared/config/robux.luau` masih 0, tidak ada tombol toko di game dan semuanya berjalan seperti biasa. Kerjakan satu bagian, lalu kabari Claude.

Langkah diambil dari dokumentasi Roblox (`production/publishing/publish-games-and-places`, `production/monetization/passes`, `developer-products`, dan `shop`, dibaca 25 Des 2026). Kalau tampilannya berbeda, berhenti dan tanyakan.

## 1. Terbitkan tanpa membuka ke umum

Pass dan produk hanya bisa dibuat untuk game yang sudah diterbitkan. Game baru hanya bisa dimainkan oleh Anda dan orang yang Anda beri akses, sampai Anda sendiri merilisnya.

1. Pastikan Studio tersambung ke kode M3. **Claude yang menyiapkannya**, karena Rojo biasanya tersambung ke M2.
2. Di Studio: **File → Publish**. Isi nama dan deskripsi, lalu **Save**.
3. Jangan lanjut ke pertanyaan umur atau tombol **Publish** yang merilis ke umum. Itu urusan M4.
4. Periksa di [Creator Dashboard](https://create.roblox.com/dashboard/creations) → game Anda → **Publish settings → Manage Audience → Manage access**: tab **Public** harus tetap mati.

## 2. Buat 4 pass

**Creator Dashboard → game Anda → Monetization → Passes → Create pass.** Gambarnya paling besar 512 × 512 dan akan dipotong bulat.

| Kunci di config | Nama | Deskripsi | Saran harga |
|---|---|---|---|
| `cash2x` | 2x Cash | Every client pays double, in every city. | 249 |
| `autopatch` | Auto-Patch | All cables are plugged in for you. Works after your first session. | 149 |
| `slot` | Extra Client Spot | One more client can wait, on a sofa of their own. | 79 |
| `vip` | VIP Studio | Gold trim on your plot and a VIP sign over your head. Looks only. | 99 |

## 3. Buat 5 produk dan 6 kotak

**Monetization → Developer Products → Create developer product.**

| Kunci di config | Nama | Deskripsi | Saran harga |
|---|---|---|---|
| `cash_small` | Tip jar | A pack of Cash, right away. It grows with your studios. | 49 |
| `cash_medium` | Record deal | A pack of Cash, right away. It grows with your studios. | 149 |
| `cash_large` | World tour | A pack of Cash, right away. It grows with your studios. | 399 |
| `boost` | Hit song | Clients pay 50% more for 30 minutes of play. | 59 |
| `rush` | Rush hour | Clients come twice as fast for 15 minutes of play. | 29 |

**Enam kotak Encore** (D56) juga produk, dengan cara yang sama. Di game mereka tidak ada di toko, tetapi di Encore Hall di tengah peta (D57):

| Kunci di config | Nama | Deskripsi | Saran harga |
|---|---|---|---|
| `case_guitar` | Guitar Case | One of two instruments. Each one raises the reputation you earn. Chances are shown in the game. | 199 |
| `case_keyboard` | Keyboard Case | sama | 199 |
| `case_drums` | Covered Drums | sama | 199 |
| `case_sax` | Sax Case | sama | 199 |
| `case_violin` | Violin Case | sama | 199 |
| `case_mic` | Mic Flight Case | sama | 199 |

Kotak ini **item acak berbayar**, jadi ada dua hal yang wajib:

1. **Jangan tampilkan keenamnya di toko luar game** (biarkan tidak **Listed**). Roblox mewajibkan peluang terlihat sebelum membeli, dan itu hanya bisa di dalam game.
2. Di kuesioner konten game, jawab **ya** untuk pertanyaan tentang item acak berbayar. Kuesioner itu Anda sendiri yang mengisi.

Harga adalah keputusan Anda. Yang perlu diketahui, dari `tools/pace` dengan pemain cekatan:

| Yang dibeli | Pro Studio terbuka di menit ke- | Arti |
|---|---|---|
| Tidak ada | 200 | pembanding |
| 2x Cash | 127 | paling kuat |
| Hit song, menyala terus | 143 | kuat |
| Auto-Patch | 189 | lebih banyak soal kenyamanan daripada kecepatan |
| Rush hour, menyala terus | 193 | lemah untuk pemain yang tangannya sudah penuh |
| Extra Client Spot | 193 | lemah |

Rush hour dan Extra Client Spot jangan dihargai mahal: pemain yang merasa dirugikan akan menulisnya di ulasan.

## 4. Ambil id-nya

Arahkan kursor ke gambar pass atau produk → tombol **⋯** → **Copy Asset ID**. Kirim sembilan angka itu ke Claude beserta namanya, atau isi sendiri di `src/shared/config/robux.luau`, di baris `id = 0` yang kuncinya sama. Id ini bukan rahasia.

Kalau baru sebagian yang dibuat, isi yang ada saja. Yang masih 0 tetap tersembunyi.

## 5. Uji sebelum dirilis

1. **Di Studio** pembelian hanya pura-pura: jendelanya muncul, Robux tidak berkurang. Beli setiap pass dan produk sekali.
2. **Di versi yang sudah terbit** pembelian memakai Robux sungguhan. Cukup satu produk termurah, dari akun Anda sendiri. Keluar, masuk lagi, dan periksa Cash-nya tidak bertambah dua kali.
3. Nomor seri alat band juga baru bisa diuji di versi terbit (D49).

## 6. Setelah semua lolos

Produk yang **Listed** juga tampil di toko bawaan Roblox dan di luar game. Kodenya siap untuk itu: pembelian yang terjadi di luar game dibayarkan saat pemain masuk. Free trial untuk pass juga aman, karena game tidak pernah menyimpan siapa yang punya pass.

Jangan pernah menghapus produk yang pernah terjual dari config. Pembelian yang belum sempat dibayarkan akan tersangkut.

## 7. Suara (sudah diunggah, gratis)

Dua berkas suara (27 Des 2026) dan tiga berkas lagu (3 Jan 2027) sudah diunggah Claude lewat Chrome Anda, tanpa biaya. Anda tidak perlu melakukan apa-apa.

- `encore_openings_sound_2`, nomor aset 96885334020641: animasi buka kotak. Nomornya ada di `sound.id` di `src/shared/config/caseScenes.luau`.
- `encore_game_sounds`, nomor aset 128722599665972: semua suara lain. Nomornya ada di `id` di `src/shared/config/soundSheet.luau`.
- `encore_openings_sound` (115458819245802) adalah versi lama dan tidak dipakai lagi.
- Lagu klien, diunggah 3 Jan 2027: `encore_songs_1` (125532989235530), `encore_songs_2` (119324498655170), dan `encore_songs_3` (130508107812728). Nomornya ada di `src/shared/config/songs.luau`. Cara menggantinya: `art/music/README.md`.

- Game yang memakainya harus milik akun yang sama (EruinSantono). Kalau game-nya nanti pindah ke grup, beri izin di halaman **Permissions** suara itu.
- Mengganti suaranya berarti mengunggah berkas baru dan mengganti nomornya. Cara membuat berkasnya: `art/sound/README.md`.
- **Sebelum game terbit:** daftar di stability.ai/license (gratis untuk pendapatan di bawah 1 juta dolar per tahun), dan tulis `Powered by Stability AI` di deskripsi game.
- Jangan mengarsipkan kedua suara dan ketiga lagu yang dipakai di Creator Dashboard.
