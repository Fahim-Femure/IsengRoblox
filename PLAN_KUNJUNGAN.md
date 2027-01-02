# PLAN: kunjungi studio pemain lain

Status: **tahap A (hiasan) selesai di cabang `hiasan` (D72).** Tahap B sampai D masih rancangan. Permintaan pemilik, 27 Des 2026: "Kunjungi studio. Rancangan melihat dan memberi suka pada studio pemain lain, tanpa kode dulu." Rujukan: `GDD.md` 9 (kunjungi studio, opsional) dan 16.4, `MAP.md` §1.

## Tujuan
Pemain punya alasan untuk menghias, dan alasan untuk melihat plot tetangganya. Tetap opsional: tidak ada progres yang butuh pemain lain (GDD pilar 1).

## Yang sudah ada (dibaca dari kode)
| Hal | Keadaan sekarang |
|---|---|
| Masuk ke studio orang lain | **Sudah bisa**, cukup berjalan kaki. Tidak ada penghalang, dan atapnya terbuka di layar siapa pun yang masuk (`world/Roofs`). |
| Menyentuh alat atau kabel orang lain | Tidak bisa. Server hanya mengubah plot milik pengirim permintaan. |
| Pergi ke plot orang lain | Tidak ada jalannya. Teleport hanya ke rumah sendiri, Encore Hall, Trading Post, dan Music Store. |
| Tahu siapa yang layak dikunjungi | Tidak ada. |
| Pemain per server | Paling banyak 6, satu plot masing-masing. |
| Hiasan yang bisa dibeli | **Hanya 5**: poster, karpet bundar, lampu, bass trap, dan diffuser. |

Jadi "melihat" sebagian besar sudah ada. Yang kurang: cara menemukan dan pergi ke sana, cara memberi suka, dan **sesuatu yang membedakan studio satu dengan yang lain**.

## Rancangan

### 1. Namanya "Applause", bukan "like"
Pemain memberi tepuk tangan. Lebih cocok dengan studio musik, dan tidak meniru ikon hati yang umum.

### 2. Alur pemain
1. **Teleport**, kartu kelima: **Neighbors**. Kartunya mati dan bertuliskan "Nobody else is here" kalau server sepi.
2. Daftar pemain di server ini: nama, jumlah studio, Comfort total, jumlah applause, dan tombol **Visit**. Yang paling jarang dikunjungi hari ini ada di atas, supaya pemain baru juga kebagian tamu.
3. **Visit** membawa ke halaman depan plot orang itu, dengan kereta yang sama seperti perjalanan lain.
4. Di plot orang lain muncul satu kotak kecil di bawah layar: "Ada's studios", jumlah applause, dan tombol **Applaud**. Kotak ini juga muncul kalau pemain datang berjalan kaki, dan hilang saat ia pergi.
5. Setelah ditekan: not musik naik dari tempat pemain berdiri, tombolnya menjadi "Applauded today", dan pemilik melihat angka applause di gerbangnya bertambah.
6. **Pulang** tetap lewat Teleport, Home.

Klien pemain sendiri tetap berjalan selama ia berkunjung, dan kotak Accept / Start di atas layar tetap berfungsi dari sana.

### 3. Aturan
| Aturan | Nilai awal | Alasan |
|---|---|---|
| Satu applause per pemilik per hari (UTC) | 1 | Tidak bisa ditekan berulang |
| Applause yang bisa diberikan per hari | 5 | Sebanyak tetangga di satu server |
| Harus sudah bermain | 30 menit | Akun kedua tidak dibuat hanya untuk ini |
| Harus berada di plot itu | ya, dicek server | Tidak bisa dari jauh |
| Untuk diri sendiri | tidak bisa | |
| Membatalkan atau memberi nilai buruk | tidak ada | Tidak ada cara menyakiti orang lain |

**Applause tidak memberi Cash, reputasi, atau Brand Equity**, kepada pemberi maupun penerima. Kalau ada hadiahnya, orang akan bertukar applause dengan akun kedua, dan angkanya tidak berarti lagi. Yang didapat pemilik:
- angka di gerbang plotnya;
- tempat di papan peringkat;
- dua pencapaian baru: "First Applause" (1) dan "Crowd Favorite" (50).

Tidak ada pesan, komentar, atau tulisan bebas antar pemain, jadi tidak ada teks yang perlu disaring.

### 4. Papan peringkat
Kaset di taman punya dua sisi dan keduanya terpakai. Sisi B bergantian setiap 20 detik: "MOST SESSIONS THIS WEEK", lalu "MOST APPLAUSE THIS WEEK". Hitungan mingguan, supaya pemain baru punya kesempatan setiap Senin.

### 5. Hiasan: bagian yang menentukan
Dengan 5 hiasan, hampir semua studio terlihat sama, dan applause tidak menilai apa-apa. Karena itu rancangan ini menyertakan **12 hiasan baru**, dibuat dari Part seperti alat musik kota (tanpa unggahan):

| Tempat | Hiasan |
|---|---|
| Dinding | jam metronom, rak piringan hitam, pigura piringan emas, papan setlist, tiga poster konser |
| Lantai | sofa, peti roadcase, tanaman dalam drum, karpet panjang, karpet bentuk pick |
| Berdiri | lampu sorot kecil tanpa silau, rak gitar pajangan |

- Harganya bertingkat dari studio pertama sampai terakhir, jadi selalu ada yang bisa dikejar.
- Setiap hiasan memberi 1 sampai 2 Comfort. Bayaran klien punya batas Comfort sendiri, jadi menambah hiasan sesudah batas itu murni untuk gaya dan tidak merusak ekonomi.
- Nama dan bentuknya tidak memakai merek atau band nyata.

### 6. Data
- Simpanan versi 13 (12 dipakai D77): `applause = { total, week, given }`. `given` berisi hari dan id pemilik yang sudah diberi hari itu, paling banyak 5.
- Pemberi dan penerima ada di server yang sama, jadi server mengubah kedua simpanan yang sedang terbuka. Tidak perlu transfer tiga langkah seperti trade, karena tidak ada barang yang bisa hilang atau berlipat. Risiko terburuk: satu applause tidak tercatat kalau server mati.
- Papan mingguan: `TopApplause_v1_<minggu>`, dengan cara yang sama seperti sesi.
- Pindah kota tidak menghapus applause.

### 7. Berkas
- Murni, dengan tes: `config/applause`, `social/Applause` (boleh atau tidak, catat, hitung per minggu), `config/decor` dan `config/shop` (hiasan baru), `collection/Charts` (daftar ketiga), `collection/Achievements`.
- Server: `VisitService` (daftar tetangga, pergi ke plot, applause). Dua remote baru, dibatasi dan divalidasi: `RequestVisit(userId)` dan `RequestApplaud()`. Pemilik plot tidak dikirim klien; server melihat sendiri di plot siapa pemain berdiri.
- Layar: `VisitController`, satu kartu di `ui/TravelView`, daftar memakai `Panel` yang sudah ada. Kotak applause mendaftar supaya tidak menutupi yang lain di HP.

## Tahap
| Tahap | Isi | Selesai jika |
|---|---|---|
| A, selesai | 12 hiasan baru | Dua studio dengan isi berbeda langsung terlihat beda; simulator menunjukkan kecepatan progres tidak berubah |
| B | Neighbors, Visit, Applaud, angka di gerbang | Dua pemain di Studio saling berkunjung dan memberi applause; percobaan curang ditolak server |
| C | Papan mingguan dan dua pencapaian | Applause dari dua pemain muncul di kaset |
| D (nanti) | **Studio of the Week**: salinan studio juara minggu lalu berdiri di satu plot kosong | Lihat di bawah |

**Tentang tahap D.** Saat game baru terbit, server sering berisi satu orang, dan kunjungan tidak berguna baginya. Satu plot kosong bisa memajang salinan studio juara dari server lain, hanya untuk dilihat. Ini perlu menyimpan salinan plotnya di DataStore dan membangun plot tanpa pemilik, jadi baru layak setelah ada cukup pemain. ProfileStore yang dipakai sudah bisa mengirim pesan ke simpanan pemain yang sedang tidak bermain (`MessageAsync`), sehingga applause untuk juara tetap sampai.

## Risiko
| Risiko | Penanganan |
|---|---|
| Tamu berdiri menghalangi pemilik menata | Aturan penempatan tidak menghitung orang, dan `makeRoom` sudah memindahkan siapa pun yang berdiri di tempat studio baru. Dicoba di tahap B. |
| Saling bertukar applause | Tidak ada hadiahnya, dan paling banyak satu per pasangan per hari |
| Layar HP penuh | Kotak applause hanya muncul di plot orang lain, tempat bar kabel dan Inventory tidak dipakai |
| Beban di HP karena hiasan bertambah | Setiap hiasan paling banyak 40 Part; batas 60 barang sekali taruh tetap berlaku. Diukur di Studio. |

## Keputusan untuk pemilik
1. **Nama "Applause"**, atau tetap "Like"? Saran: Applause.
2. **Tanpa hadiah apa pun?** Saran: ya, supaya angkanya jujur.
3. **Hiasan dulu (tahap A)?** Saran: ya. Tanpa itu kunjungan cepat membosankan. Hiasan juga berguna untuk pemain yang bermain sendirian.

## Tidak termasuk
Komentar atau buku tamu (butuh penyaringan teks dan berisiko untuk pemain anak), hadiah barang satu arah (ditolak di D68), membantu memasang kabel di studio orang lain, dan pindah ke server teman.
