# AUDIT dari sudut pandang pemain, 27 Des 2026

Permintaan pemilik: uji game di Roblox Studio sebagai auditor dari sudut pandang pemain, periksa logika, kepuasan bermain, desain, dan UI/UX, lalu beri tahu apa yang harus diperbaiki.

**Cara mengujinya.** Game dijalankan di Studio dari cabang `m5-trading` (`0d7395d`) lewat server otomatisasi bawaan Studio: klik mouse, tombol, dan ketukan sungguhan, bukan perintah langsung. Dimainkan sebagai pemain baru di PC (1366 × 768 dan 1920 × 1080) dan di layar HP (800 × 360), sampai pindah kota, ditambah satu tes dengan dua pemain untuk trade. Bagian tengah dan akhir game dicapai dengan menu Admin.

**Belum diuji:** HP sungguhan (sentuhan dan kelancaran), simpan dan muat (API Studio mati), pembelian Robux, dan lebih dari dua pemain.

Kolom *Status* diisi oleh Revisi 9 (`REVISI_9.md`) dan Revisi 10 (`REVISI_10.md`), cabang `revisi-10`. Dari 35 temuan: 32 selesai dan 3 sebagian (B1, B2, C14).

## A. Memblokir pemain baru

| # | Masalah | Bukti | Status |
|---|---|---|---|
| A1 | **Kabel pertama di tutorial selalu ditolak, tanpa pesan apa pun.** Tampilan Wire bisa dibuka dari mana saja, tetapi server menolak kabel kalau pemain berdiri lebih dari 40 stud dari colokannya. | Studio di tempat yang disarankan game berjarak 37 sampai 46 stud dari lingkaran tempat pemain berdiri. Kabel ditarik dari mikrofon ke mixer: hilang begitu saja, di PC dan di HP. Dari dalam studio berhasil. Di Pro Studio 5 dari 24 colokan juga terlalu jauh dari pintunya. `server/services/StudioService` (`MAX_REACH`), sisa dari plot kecil di M1. Gambar 1. | Selesai. Server tidak lagi mengukur jarak karakter ke colokan. Dicoba: kelima kabel tutorial masuk, di PC dan di HP. |
| A2 | **Di PC, tombol Place tidak bisa dipakai.** Studio (dan alat) mengikuti mouse, jadi saat mouse menuju tombol Place, studionya terseret ke tempat terlarang. Tutorial terus menunjuk tombol itu. | "This stays free", tombolnya mati, dan pesannya tertutup gelembung "Tap here". Kalimat tutorial untuk langkah ini tidak pernah tampil. Gambar 2. | Selesai. Dengan mouse, klik langsung membangun; tombol Place hanya untuk jari. |

## B. Membuat permainan terasa hambar

| # | Masalah | Bukti | Status |
|---|---|---|---|
| B1 | **Tidak ada musik.** Game studio musik ini sunyi, juga saat band bermain. | Selama sesi tidak ada satu pun suara milik game. | Sebagian. Klik, uang, bangunan, kabel, dan klien sudah bersuara (D70). Musik saat band bermain sudah terpasang, dan mutunya mengikuti kabel (D77); lagunya sendiri belum dibuat. |
| B2 | **Sesi hanya menunggu.** 20 detik tanpa apa pun untuk dilihat atau dilakukan. | Tidak ada lampu, not, atau penonton. Semua klien bermain persis 20 detik. | Sebagian. Not musik naik dari pemain dan speaker, sewarna kabelnya. Pemutar musiknya siap, lagunya belum (B1, D77). |
| B3 | **Ruang baru kosong dan tidak ada yang memberi tahu isinya.** Setelah membeli Practice Room (400 Cash), HUD langsung menyuruh mengejar Band Room (16K). Practice Room butuh sekitar 900 Cash alat lagi. | Simulator: ruang dibeli menit 9, baru menghasilkan menit 18, setelah sekitar 20 sesi dengan klien dan bayaran yang hampir sama. Terulang di Band Room (34 lalu 46) dan Recording Studio (72 lalu 84). Tab ruang kosong bertuliskan "Free". Gambar 3. | Selesai. HUD: "Fill the Practice Room, 5 pieces to buy for 486 Cash", dengan daftar, "Buy all", dan "Place it". |
| B4 | **Mutu sesi tidak terlihat.** Pemain hanya melihat "+54 +1". Tidak ada yang menjelaskan apa itu "great session" di Quests, apa itu Comfort, atau apa yang menaikkan bayaran. | Satu poster 30 Cash membuat reputasi per sesi tiga kali lipat (+1 menjadi +3), tetapi game tidak pernah mengatakannya. | Selesai. "Loved it!", "Bare room", dan seterusnya di bawah bayaran, dan "Comfort 0 of 2" di kotak klien. |
| B5 | **Bayaran di daftar klien salah saat ruangnya sibuk.** Pengali ruangan tidak ikut dihitung. | Garage Duo tertulis 95 saat Band Room sibuk, dan 3.96K saat kosong. Pemain bisa menolak klien yang justru paling mahal. Gambar 4. | Selesai. |
| B6 | **Staf datang terlambat.** Teknisi baru terbeli sekitar menit 53, resepsionis menit 54. Sampai saat itu setiap klien butuh dua ketukan. | Simulator, 90 menit dengan staf. | Selesai. Teknisi 2.500 Cash dan resepsionis 4.000: menit 21 dan 23 di simulator. HUD menyarankannya. |

## C. UI dan UX

| # | Masalah | Bukti | Status |
|---|---|---|---|
| C1 | **Di HP colokan hanya 7 sampai 9 piksel** (yang nyaman sekitar 44). Di Band Room 5 sampai 8 piksel, sepuluh berjejer. | Dua kotak di atas dan bar di bawah menyisakan sekitar 100 piksel untuk ruangannya. Gambar 5. | Selesai di layar tiruan 800 × 360: 16 sampai 28 piksel, kamera mendekat ke kabel berikutnya. HP sungguhan belum. |
| C2 | Panel toko di PC menutupi jumlah Cash dan tombol Roblox di pojok kiri atas. | 1366 × 768 dan 1920 × 1080. Di HP sudah benar. Gambar 6. | Selesai. |
| C3 | Jendela bertumpuk: Teleport dengan Clients, Quests, Build, atau Shop; Inventory dengan Clients, Teleport, atau Shop. | Semua pasangan jendela dicoba. Gambar 6. | Selesai. Satu jendela pada satu waktu. |
| C4 | Tombol pertama di kiri atas bernama "Shop", tetapi isinya toko Robux. Toko alat hanya ada di balik "Teleport". | | Selesai. Tombolnya "Robux", dan rak Inventory yang kosong punya tombol ke Music Store. |
| C5 | Di PC bar kabel (Basic, Premium, Suggest) selalu tampil, juga di jalan dan di Encore Hall. | | Selesai. Hanya di dalam studio dan di tampilan Wire. |
| C6 | Tab studio terpotong mulai dari studio keempat. | 1366 × 768 dan 1920 × 1080. | Selesai. |
| C7 | Teks terpotong: kartu toko Robux ("... 8 per second. Works", "The clock stops") dan semua penjelasan barang di toko alat. | | Selesai. Teks mengecil sampai muat. |
| C8 | Tab studio masih menulis "Low signal" saat kotak di atas sudah menulis "ready". | `ClientPanelController`: tab tidak ikut diperbarui saat sinyal berubah. | Selesai. |
| C9 | Kabel Premium tidak berguna setelah dibeli sampai pemain menekan "Premium" dan mencabut-pasang semua kabel. Tidak ada yang memberi tahu. | | Selesai. Saat dibeli, kabel Premium langsung menggantikan semua yang biasa. |
| C10 | Pesan "bought" tertutup tombol "Browse ...". | | Selesai. |
| C11 | Setiap kali membeli, semua gambar barang hilang sekejap. | Rekaman layar. | Selesai. Direkam lagi: tidak ada gambar yang hilang. |
| C12 | Urutan barang di rak teracak: mixer 2, 8, ampli, 4, 16. | `config/store`: pengurutan yang tidak stabil. | Selesai. |
| C13 | Klien yang tidak bisa dilayani hanya ditulis "missing gear", dengan tombol Accept yang tetap menyala. | Gambar 3. | Selesai. "Practice needs 1 more Dynamic Mic and 4-Channel Mixer", tombolnya "Not yet" dan mati. |
| C14 | Tidak ada pengaturan (suara), dan alat yang salah beli tidak bisa dijual. | | Selesai. Alat bisa dijual separuh harga, dan tombol suara ada di HUD (D77). |
| C15 | Di HP kecil tombol harga di toko Robux terpotong. | | Selesai di layar tiruan. |
| C16 | Pesan menyebut "Tap Suggest connection", tombolnya bernama "Suggest". | | Selesai. |

## D. Dunia dan desain

| # | Masalah | Bukti | Status |
|---|---|---|---|
| D1 | Semua tulisan di Music Store hilang kalau dilihat lewat jendelanya. | Bahan `Glass` di Roblox menyembunyikan tulisan di belakangnya. Gambar 7. | Selesai. Jendelanya bukan bahan `Glass` lagi. |
| D2 | Ikon papan Cashier error di Output. Kalau toko termuat lebih dulu dari skripnya, error ini bisa mematikan label harga dan ketukan di seluruh toko. | `IconShapes:279`, dari `StoreWorld`. Bagian kedua belum pernah terlihat, hanya terbaca dari kodenya. | Selesai, dan setiap ikon papan toko sekarang dites. |
| D3 | "+1.6 Cash/s" terpotong dinding, dan terbaca seperti uang yang datang sendiri padahal tidak. | | Selesai. "Up to 14.6 Cash/s", dan tidak lagi masuk ke dinding. |
| D4 | Nama alat dan nama pemain band bertumpuk di dalam ruangan. | Gambar 8. | Selesai. Nama alat menyingkir untuk nama orang yang berdiri di situ. |
| D5 | "Garage Duo" dan "Podcast Duo" datang sendirian, dan gitarnya berdiri sendiri tanpa pemain. | Gambar 8. | Selesai. Keduanya datang berdua. |
| D6 | "Set up" mengisi studio tanpa terlihat: kamera tetap di luar. | | Selesai. Kamera melihat ke dalam dulu, baru alatnya muncul. |
| D7 | Papan Cashier menutupi hampir separuh layar HP saat pemain berdiri di meja kabel. | | Selesai. Papannya digantung lebih tinggi. |

## E. Jangka panjang

| # | Masalah | Bukti | Status |
|---|---|---|---|
| E1 | Kota baru tidak membawa klien atau alat baru, padahal GDD bagian 6 menjanjikannya. | Kota 1 selesai menit 124, kota 2 butuh 102 menit, kota 3 butuh 95 menit, dengan isi yang sama. | Selesai (D71). Setiap kota punya satu jenis klien dan satu alat musik yang tidak ada di kota lain. |
| E2 | Tidak ada klien langganan, papan peringkat, atau lencana. | GDD 4.3, 9, dan 16.4. | Selesai (D71): klien langganan, papan peringkat di taman, dan 11 pencapaian. Lencananya tinggal dibuat pemilik (`PANDUAN_LENCANA.md`); tanpa itu pencapaian tetap jalan. |
| E3 | Daftar "KEEP" sebelum pindah kota tidak menyebut isi kotak Encore dan pass, padahal keduanya tetap ada. | | Selesai. |
| E4 | Menyambung kabel kurang berarti setelah tutorial: tanpa satu kabel pun klien tetap membayar 38 persen. | Dihitung dari aturan game. | Selesai. Sesi tanpa suara ditolak sekali dengan penjelasan; menekan lagi tetap memulainya, supaya tidak ada klien yang tersangkut. |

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
