# AUDIT dari sudut pandang pemain, 27 Des 2026

Permintaan pemilik: uji game di Roblox Studio sebagai auditor dari sudut pandang pemain, periksa logika, kepuasan bermain, desain, dan UI/UX, lalu beri tahu apa yang harus diperbaiki.

**Cara mengujinya.** Game dijalankan di Studio dari cabang `m5-trading` (`0d7395d`) lewat server otomatisasi bawaan Studio: klik mouse, tombol, dan ketukan sungguhan, bukan perintah langsung. Dimainkan sebagai pemain baru di PC (1366 × 768 dan 1920 × 1080) dan di layar HP (800 × 360), sampai pindah kota, ditambah satu tes dengan dua pemain untuk trade. Bagian tengah dan akhir game dicapai dengan menu Admin.

**Belum diuji:** HP sungguhan (sentuhan dan kelancaran), simpan dan muat (API Studio mati), pembelian Robux, dan lebih dari dua pemain.

Kolom *Status* diisi oleh Revisi 9 (`REVISI_9.md`).

## A. Memblokir pemain baru

| # | Masalah | Bukti | Status |
|---|---|---|---|
| A1 | **Kabel pertama di tutorial selalu ditolak, tanpa pesan apa pun.** Tampilan Wire bisa dibuka dari mana saja, tetapi server menolak kabel kalau pemain berdiri lebih dari 40 stud dari colokannya. | Studio di tempat yang disarankan game berjarak 37 sampai 46 stud dari lingkaran tempat pemain berdiri. Kabel ditarik dari mikrofon ke mixer: hilang begitu saja, di PC dan di HP. Dari dalam studio berhasil. Di Pro Studio 5 dari 24 colokan juga terlalu jauh dari pintunya. `server/services/StudioService` (`MAX_REACH`), sisa dari plot kecil di M1. Gambar 1. | |
| A2 | **Di PC, tombol Place tidak bisa dipakai.** Studio (dan alat) mengikuti mouse, jadi saat mouse menuju tombol Place, studionya terseret ke tempat terlarang. Tutorial terus menunjuk tombol itu. | "This stays free", tombolnya mati, dan pesannya tertutup gelembung "Tap here". Kalimat tutorial untuk langkah ini tidak pernah tampil. Gambar 2. | |

## B. Membuat permainan terasa hambar

| # | Masalah | Bukti | Status |
|---|---|---|---|
| B1 | **Tidak ada musik.** Game studio musik ini sunyi, juga saat band bermain. | Selama sesi tidak ada satu pun suara milik game. | |
| B2 | **Sesi hanya menunggu.** 20 detik tanpa apa pun untuk dilihat atau dilakukan. | Tidak ada lampu, not, atau penonton. Semua klien bermain persis 20 detik. | |
| B3 | **Ruang baru kosong dan tidak ada yang memberi tahu isinya.** Setelah membeli Practice Room (400 Cash), HUD langsung menyuruh mengejar Band Room (16K). Practice Room butuh sekitar 900 Cash alat lagi. | Simulator: ruang dibeli menit 9, baru menghasilkan menit 18, setelah sekitar 20 sesi dengan klien dan bayaran yang hampir sama. Terulang di Band Room (34 lalu 46) dan Recording Studio (72 lalu 84). Tab ruang kosong bertuliskan "Free". Gambar 3. | |
| B4 | **Mutu sesi tidak terlihat.** Pemain hanya melihat "+54 +1". Tidak ada yang menjelaskan apa itu "great session" di Quests, apa itu Comfort, atau apa yang menaikkan bayaran. | Satu poster 30 Cash membuat reputasi per sesi tiga kali lipat (+1 menjadi +3), tetapi game tidak pernah mengatakannya. | |
| B5 | **Bayaran di daftar klien salah saat ruangnya sibuk.** Pengali ruangan tidak ikut dihitung. | Garage Duo tertulis 95 saat Band Room sibuk, dan 3.96K saat kosong. Pemain bisa menolak klien yang justru paling mahal. Gambar 4. | |
| B6 | **Staf datang terlambat.** Teknisi baru terbeli sekitar menit 53, resepsionis menit 54. Sampai saat itu setiap klien butuh dua ketukan. | Simulator, 90 menit dengan staf. | |

## C. UI dan UX

| # | Masalah | Bukti | Status |
|---|---|---|---|
| C1 | **Di HP colokan hanya 7 sampai 9 piksel** (yang nyaman sekitar 44). Di Band Room 5 sampai 8 piksel, sepuluh berjejer. | Dua kotak di atas dan bar di bawah menyisakan sekitar 100 piksel untuk ruangannya. Gambar 5. | |
| C2 | Panel toko di PC menutupi jumlah Cash dan tombol Roblox di pojok kiri atas. | 1366 × 768 dan 1920 × 1080. Di HP sudah benar. Gambar 6. | |
| C3 | Jendela bertumpuk: Teleport dengan Clients, Quests, Build, atau Shop; Inventory dengan Clients, Teleport, atau Shop. | Semua pasangan jendela dicoba. Gambar 6. | |
| C4 | Tombol pertama di kiri atas bernama "Shop", tetapi isinya toko Robux. Toko alat hanya ada di balik "Teleport". | | |
| C5 | Di PC bar kabel (Basic, Premium, Suggest) selalu tampil, juga di jalan dan di Encore Hall. | | |
| C6 | Tab studio terpotong mulai dari studio keempat. | 1366 × 768 dan 1920 × 1080. | |
| C7 | Teks terpotong: kartu toko Robux ("... 8 per second. Works", "The clock stops") dan semua penjelasan barang di toko alat. | | |
| C8 | Tab studio masih menulis "Low signal" saat kotak di atas sudah menulis "ready". | `ClientPanelController`: tab tidak ikut diperbarui saat sinyal berubah. | |
| C9 | Kabel Premium tidak berguna setelah dibeli sampai pemain menekan "Premium" dan mencabut-pasang semua kabel. Tidak ada yang memberi tahu. | | |
| C10 | Pesan "bought" tertutup tombol "Browse ...". | | |
| C11 | Setiap kali membeli, semua gambar barang hilang sekejap. | Rekaman layar. | |
| C12 | Urutan barang di rak teracak: mixer 2, 8, ampli, 4, 16. | `config/store`: pengurutan yang tidak stabil. | |
| C13 | Klien yang tidak bisa dilayani hanya ditulis "missing gear", dengan tombol Accept yang tetap menyala. | Gambar 3. | |
| C14 | Tidak ada pengaturan (suara), dan alat yang salah beli tidak bisa dijual. | | |
| C15 | Di HP kecil tombol harga di toko Robux terpotong. | | |
| C16 | Pesan menyebut "Tap Suggest connection", tombolnya bernama "Suggest". | | |

## D. Dunia dan desain

| # | Masalah | Bukti | Status |
|---|---|---|---|
| D1 | Semua tulisan di Music Store hilang kalau dilihat lewat jendelanya. | Bahan `Glass` di Roblox menyembunyikan tulisan di belakangnya. Gambar 7. | |
| D2 | Ikon papan Cashier error di Output. Kalau toko termuat lebih dulu dari skripnya, error ini bisa mematikan label harga dan ketukan di seluruh toko. | `IconShapes:279`, dari `StoreWorld`. Bagian kedua belum pernah terlihat, hanya terbaca dari kodenya. | |
| D3 | "+1.6 Cash/s" terpotong dinding, dan terbaca seperti uang yang datang sendiri padahal tidak. | | |
| D4 | Nama alat dan nama pemain band bertumpuk di dalam ruangan. | Gambar 8. | |
| D5 | "Garage Duo" dan "Podcast Duo" datang sendirian, dan gitarnya berdiri sendiri tanpa pemain. | Gambar 8. | |
| D6 | "Set up" mengisi studio tanpa terlihat: kamera tetap di luar. | | |
| D7 | Papan Cashier menutupi hampir separuh layar HP saat pemain berdiri di meja kabel. | | |

## E. Jangka panjang

| # | Masalah | Bukti | Status |
|---|---|---|---|
| E1 | Kota baru tidak membawa klien atau alat baru, padahal GDD bagian 6 menjanjikannya. | Kota 1 selesai menit 124, kota 2 butuh 102 menit, kota 3 butuh 95 menit, dengan isi yang sama. | |
| E2 | Tidak ada klien langganan, papan peringkat, atau lencana. | GDD 4.3, 9, dan 16.4. | |
| E3 | Daftar "KEEP" sebelum pindah kota tidak menyebut isi kotak Encore dan pass, padahal keduanya tetap ada. | | |
| E4 | Menyambung kabel kurang berarti setelah tutorial: tanpa satu kabel pun klien tetap membayar 38 persen. | Dihitung dari aturan game. | |

## Yang sudah bagus, jangan diubah
- Bentuk gedung studio dan petanya.
- Rasa menarik kabel: ujungnya menempel ke colokan, dan kabel ikut bergerak saat alat dipindah.
- Animasi buka kotak Encore. Ini momen terbaik di game.
- Band istimewa: 32K Cash dan tawaran gitarnya terasa seperti kejadian besar.
- Pindah kota: konfirmasi dua langkah dengan daftar LOSE, KEEP, GET.
- Trade dua pemain berhasil sampai selesai: gitar dan Cash berpindah dengan benar.
- Reset karakter mengembalikan pemain ke plotnya.
- Kinerja di PC: 8 milidetik per gambar.

## Gambar
1. ![Kabel pertama ditolak](audit/01-kabel-pertama-ditolak.jpg)
2. ![Tombol Place di PC](audit/02-tombol-place-di-pc.jpg)
3. ![Ruang baru tanpa petunjuk](audit/03-ruang-baru-tanpa-petunjuk.jpg)
4. ![Bayaran salah](audit/04-bayaran-salah.jpg)
5. ![Colokan di HP](audit/05-colokan-di-hp.jpg)
6. ![Toko menutupi dompet, dan dua jendela bertumpuk](audit/06-toko-menutupi-dompet.jpg)
7. ![Tulisan hilang di balik kaca](audit/07-tulisan-hilang-di-balik-kaca.jpg)
8. ![Saat band main](audit/08-saat-band-main.jpg)
