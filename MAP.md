# MAP — Rencana desain peta

Status: v0.3, 2026-12-09. Keputusan: `DECISIONS.md` D21, D22, D24, D25 (D23 dibatalkan). Rujukan: GDD 5 (studio), 6 (kota), 16 (band istimewa, pajangan, trading), ART.md.

**Urutan kerja** (D21):
1. Denah 2D top-down berskala stud di Figma (sesi ART2D, sekarang).
2. Greybox dari blok polos di Roblox Studio, lalu uji jalan kaki, kamera HP, dan seberapa terlihat pajangan (M1).
3. Kit modular di Blender: dinding, lantai, fasad studio T1–T5 (setelah greybox lolos).

Semua angka di bawah adalah **nilai awal**. Denah boleh mengubahnya, asal alasannya dicatat.

---

## 1. Model server
- **Satu server berisi beberapa plot pribadi** yang berdampingan di sepanjang jalan bersama. Nilai awal: **6 plot per server**, sama dengan jumlah pemain maksimum server. Angka ini ada di config.
- Plot dan isinya milik satu pemain. Pemain lain bisa melihat dan berjalan di area publik plot (jalan, fasad, pajangan), tetapi tidak bisa menyentuh alat atau kabel. Hanya server yang mengubah plot (GDD 12).
- Pemain mendapat plot kosong pertama saat masuk. Saat keluar, plot dikosongkan dan disimpan.
- Solo tetap utama: semua progres bisa dicapai tanpa interaksi dengan tetangga.

## 2. Tata letak satu plot (nilai awal; diganti §7, D24)
| Zona | Isi | Ukuran awal (stud) |
|---|---|---|
| Fasad depan | papan nama studio, pintu masuk klien, tier fasad mengikuti studio tertinggi | lebar plot |
| **Area pajangan** | 6 slot `SM_Display_Pedestal` menghadap jalan, ditambah satu slot khusus Mythical (pajangan "Kolam Pasang", D18) | ±40 × 16 |
| Lobi / resepsionis | antrean klien, meja untuk merekrut staf (D40), papan pindah kota (D50) | ±24 × 16 |
| Studio 1–5 | Garage Booth → Pro Studio (GDD 5.2); studio terbuka bertahap, ukurannya membesar per tahap | 16×16 (S1) sampai 32×28 (S5) |
| Gudang / toko | dihapus dari plot; alat dibeli di Music Store bersama (D37) | — |
| Spawn pemilik | titik spawn pemain di plotnya | — |

Perkiraan ukuran plot: **±120 × 100 stud**. Denah harus memastikan:
- jalan kaki dari spawn ke studio terjauh singkat (target < 10 detik; kecepatan jalan default avatar dicek saat greybox);
- pintu dan koridor cukup lebar untuk avatar dan klien NPC;
- studio yang belum dibeli tampil sebagai lahan kosong berpagar dengan harga, supaya tujuan berikutnya terlihat.

## 3. Area bersama server
| Zona | Isi | Milestone |
|---|---|---|
| Jalan utama | menghubungkan 6 plot; jalur kedatangan klien NPC (halte, mobil van band) | M1 |
| Plaza spawn | titik masuk server, papan petunjuk ke plot | M1 |
| Papan peringkat (D71) | kaset raksasa di taman tengah, x -62, panjang 26: sisi A "Koleksi dengan valuasi tertinggi" (GDD 16.4), sisi B sesi terbanyak minggu ini | M5, sudah dibangun |
| Trading Post (D68) | tempat bertemu untuk trading (GDD 16.3): di taman tengah, x 62, panjang 37, lebar 17 | M5, sudah dibangun |
| Panggung kedatangan band istimewa | momen dramatis saat band Rare/Epic/Legendary/Mythical datang (efek per grade, D17) | M5 (ditunda dari M3, D47) |

## 4. Tema kota (prestige, GDD 6)
- Tata letak plot dan jalan **sama** di semua kota. Yang berubah: skybox, warna jalan, fasad bersama, dekorasi, dan band Legendary kota itu.
- Denah cukup satu. Ditambah satu lembar "moodboard per kota" (Rock, Jazz, Elektronik, Pop) yang hanya menunjukkan perbedaan tema.

## 5. Batas teknis
- Mobile-first: kamera default harus bisa melihat satu studio penuh tanpa terhalang dinding. Pertimbangkan atap yang bisa dibuka atau dinding yang memudar saat kamera masuk.
- Jumlah Instance per plot dibatasi (GDD 12.5). Pajangan dan efek dihitung ke dalam batas ini.
- Streaming jarak jauh (`StreamingEnabled`) perlu dicek saat greybox. Plot tetangga yang jauh boleh tampil sederhana.

## 6. Hasil yang diminta dari ART2D (denah Figma)
1. Denah satu plot, top-down, grid 4 stud, dengan zona §2, pintu, jalur jalan kaki, dan arah kamera default.
2. Denah server: 6 plot + area bersama §3 + jalur klien NPC.
3. Tampak depan fasad plot: T1 dan T5, dengan area pajangan terisi (Legendary + Mythical) dan kosong.
4. Diagram alur: pemain spawn → plot → studio; klien datang → lobi → studio → pulang; band istimewa datang → panggung → studio.
5. Moodboard tema 4 kota (satu lembar).
6. Daftar ukuran (stud) setiap zona, untuk dipakai sebagai config greybox.

Selesai jika: pemilik menyetujui denah plot dan denah server, dan daftar ukuran sudah dicatat sebagai keputusan baru di `DECISIONS.md`.

---

## 7. Plot melebar satu lantai (D24, menggantikan D23)

Revisi pemilik atas D23. Gedung 5 lantai dibatalkan karena plotnya terasa sempit untuk game tycoon dan kamera orang ketiga sulit dipakai di dalam gedung tertutup. Sebagai gantinya, plot **tetap satu lantai dan melebar ke samping** setiap kali studio baru dibeli. Model server, jalan, dan area bersama (D22 §5) tetap; denah server disesuaikan dengan lebar plot baru (gerbang R2).

### 7.1 Konsep
- **Satu tahap = satu lahan baru.** Membeli studio berikutnya membuka satu lahan di samping lahan yang sudah dimiliki, lalu studionya dibangun di lahan itu.
  - Tahap 1: lahan awal 80 (S1 Garage Booth, halaman pajangan, spawn; tempat lobi masih kosong, dibangun di tahap 2, D35).
  - Tahap 2 kanan (S2), tahap 3 kiri (S3), tahap 4 kanan (S4), tahap 5 kiri (S5). Urutan selang-seling ini menjaga spawn tetap di tengah.
  - Lahan dimiliki per tahap: 80 → 116 → 156 → 204 → 260 (kedalaman tetap 88).
- **Lahan dicadangkan penuh di server sejak awal** (260 × 88), jadi plot tetangga tidak pernah tumpang tindih. Yang berubah hanya lahan yang dimiliki pemain.
- **Lahan berikutnya** tampil sebagai tanah kosong berpagar, papan DIJUAL dengan harga, dan hologram garis (G01) studio yang akan dibangun. Lahan setelahnya tampil sebagai lahan cadangan polos.
- Progres terlihat dari jalan karena halaman depan plot ikut melebar.

### 7.2 Tata letak (urutan dari jalan ke belakang)
| Pita | Kedalaman (z) | Isi |
|---|---|---|
| Halaman depan (publik) | 0–20 | 6 pedestal pajangan (3 + 3), pulau Kolam Pasang (slot Mythical) di antara 2 jalan masuk, 2 pilon gerbang dengan papan nama per tier |
| Promenade (halaman dalam) | 20–44 | jalur terbuka lebar 24 di sepanjang plot, spawn pemilik di tengah |
| Studio, lobi | 44–88 | semua menghadap promenade; halaman belakang + pagar 3 di z 88 |

### 7.3 Aturan POV (wajib untuk greybox dan kit modular)
1. Satu lantai: semua permukaan jalan di ketinggian 0. Tidak ada tangga, lift, atau lantai atas.
2. Tanpa atap dan plafon di studio dan lobi. Tidak ada balok atau papan di atas jalur jalan; gerbang berupa 2 pilon tanpa palang atas.
3. Dinding studio setinggi 9 (modul D10) di sisi belakang dan samping. Sisi yang menghadap promenade berupa dinding rendah 3 + kaca sampai 9, supaya isi studio terlihat dari luar.
4. Promenade lebar 24 di sepanjang plot memberi ruang kamera orang ketiga. Semua studio menghadap promenade.
5. Pintu lebar 8 (D22). Gang antar-studio dan jarak ke tepi lahan minimal 4.
6. Studio terkecil 24 × 24 dan terbesar S5 48 × 36, lebih lega dari D22.
7. Benda tinggi (pilon 16, lampu) hanya di halaman depan, di luar jalur jalan.
8. Dinding yang menghalangi kamera memudar di klien (D22 §4). Kaca tidak boleh membuat kamera tersentak; jika itu terjadi di greybox, kaca diganti bingkai terbuka.
9. Spawn di tengah: studio terjauh (S4 dan S5) ±124 stud ≈ 7,8 detik jalan kaki pada WalkSpeed 16.
10. Diuji di greybox (M1) untuk empat sudut pandang: orang ketiga, orang pertama, zoom jauh, dan layar HP.

### 7.4 Ukuran (stud, final untuk config greybox: D25)
| Zona | Ukuran (x × z) | Posisi (x, z) |
|---|---|---|
| S1 Garage Booth | 24 × 24 | 100, 44 |
| S2 Practice Room | 28 × 24 | 180, 44 |
| S3 Band Room | 32 × 28 | 60, 44 |
| S4 Recording Studio | 40 × 32 (ruang rekam + ruang kontrol) | 216, 44 |
| S5 Pro Studio | 48 × 36 (ruang rekam + ruang kontrol) | 4, 44 |
| Lobi / resepsionis | 28 × 20 | 132, 44 |
| Halaman depan (publik) | 260 × 20 | 0, 0 |
| Promenade | 260 × 24 | 0, 20 |
| Slot Mythical (pulau Kolam Pasang) | 12 × 12 | 130, 4 |
| Spawn pemilik | 8 × 8 | 128, 28 |
| Plot penuh | 260 × 88 | — |
| Music Store bersama (D37) | lahan 64 × 64, di luar plot | ujung barat jalan, di antara plot 1 dan 4 |
| Green Room, ruang tunggu klien (D53) | 14,8 × 33,4; 5 tempat | 160,8, 45,6 |
| Taman di celah plot (D53) | 16 × 88, di belakang stasiun | di antara plot |
| Tepi kota (D53) | pagar dan dinding tak terlihat | 109 stud dari tengah jalan |
| Stasiun klien (D36) | 13 × 10, di celah kiri dan kanan plot | −8 dan 268, 7 |
| Lingkaran bangun ruangan berikutnya (D36) | radius 3,6 | 8 stud di depan ruangan |

### 7.5 Hasil ART2D dan gerbang persetujuan
- **R1** (disetujui pemilik): denah plot penuh, 5 tahap pertumbuhan + tampak 3/4 tahap 1, 3, 5, diagram kamera & POV. File di `art/concept/map/expand/`, halaman Figma "Plot melebar (D24)".
- **R2** (disetujui pemilik, D25): denah server baru 984 × 200 (6 plot 260 × 88, celah 16, area bersama tetap dari D22), tampak malam, dan fasad studio per tier. Tabel §7.4, ukuran server, dan posisi area bersama dicatat di D25.

## 8. Plot bebas (D54, menggantikan §7.1, §7.2, dan §7.4)

Pemain menaruh studionya sendiri, sebanyak dan sejenis apa pun, selama muat. Tidak ada lagi lahan per tahap: seluruh plot milik pemain sejak awal.

| Hal | Nilai |
|---|---|
| Plot (D57) | 400 × 176 (tadinya 320 × 140). Tengahnya di x 200 |
| Tidak boleh dibangun | halaman depan x 164–248, z 0–44; lobi dan Green Room x 200–248, z 44–82; Panggung Encore x 137–163, z 0–16; 4 stud pertama sepanjang trotoar |
| Panggung Encore (D56) | tengahnya x 150, z 9,6; lebar 23, tinggi 14; muncul setelah pemilik membuka kotak pertama |
| Tinggi ruang studio (D57) | 15, 16, 18, 20, 22 (Garage, Practice, Band, Recording, Pro) |
| Grid | 2 stud, putaran per 90 derajat |
| Jarak | 2 antar-studio, 2 ke tepi plot, 6 bebas di depan pintu |
| Jalan | semua pintu harus tetap bisa dicapai dari gerbang |
| Meja gambar (membuka daftar bangun) | x 170, z 39 |
| Lobi | muncul bersama studio kedua |
| Stasiun klien | x −8 dan 408 |

Aturannya di `src/shared/plot/Site.luau`, dipakai server dan klien; angkanya di `config/plot`. Rumput tetap berisi pohon sampai ada yang dibangun di situ, dan jalan setapak ke tiap pintu dibuat sendiri mengitari bangunan.

**Bangunan studio** (D60): bentuk luar di `src/server/lib/Houses.luau`, isi ruangan di `src/server/lib/Shells.luau`. Masing-masing alat studio raksasa, dari halaman "Gedung Studio" di Figma. Namanya tertulis di gedung, pendapatannya di atas pintu.

| Studio | Bentuk | Tinggi total | Dalam | Karpet (D66) |
|---|---|---|---|---|
| Garage Booth 36 × 32 | ampli gitar kombo: jendela speaker, panel kenop miring, pegangan | 24 | busa, selimut, bass trap | kain speaker dengan lis merah |
| Practice Room 44 × 36 | metronom di atas tuts piano, pad sampler di sisi | 41 | panel kain, difuser kayu | ubin dengan empat pad |
| Band Room 52 × 40 | badan drum dengan satu set drum di atap | 43 | kain merah, busa, difuser kayu | kulit drum |
| Recording Studio 60 × 48 | mesin pita: dua gulungan, dua meter jarum, tombol di atas pintu | 41 | difuser sepanjang dinding belakang, lampu REC | dua gulungan pita |
| Pro Studio 72 × 52 | meja mixer sembilan kanal dengan mic raksasa | 73 | difuser berlampu, panel gelap dan emas | kanal mixer dengan fader |

Hiasan samping dan belakang keluar paling jauh 0,9 stud, supaya dua gedung berjarak 2 stud tidak bersentuhan.

§7.3 butir 2 dan 3 (tanpa atap, sisi depan rendah) tidak berlaku lagi: atap menyingkir di layar pemain yang sedang di dalam, dan sisi depan ikut memudar dalam tampilan dekat (`client/world/Roofs`).

**Area bersama sejak D57.** Titik 0, 0 dunia adalah tengah peta.

| Hal | Nilai |
|---|---|
| Bulevar | 68 stud dari plot ke plot: trotoar 5, lajur 10, taman 38, lajur 10, trotoar 5 (`config/plot.street`) |
| Trading Post (D68) | tengahnya x 62, z 0; dua piringan berjari-jari 6,6 dan mixer di antaranya; pemain tiba di atas piringan |
| Encore Hall | di titik 0, 0; jari-jari 18; enam podium pada jarak 11,5; atap di ketinggian 14 |
| Music Store | lahan 64 × 131; toko z 16–60, Instrument Hall z 60–126, pintunya di kanan belakang toko |
| Instrument Hall | enam baris berjarak 10 stud; isi tiap baris ada di `config/store` (`hall.rows`) |

## 9. Gaya peta (D58)

Sumber: halaman "Gaya Peta" di Figma. Warna dan jaraknya ada di `config/town`, bendanya di `src/server/lib/Props.luau` dan `Trees.luau`.

| Benda | Ukuran |
|---|---|
| Jalur rumput | 7 stud, 21 di luar pagar kota; mengikuti sumbu x dunia, jadi menyambung antar plot |
| Tuts penyeberangan | 9 × 10 stud di tiap lajur, di depan setiap gerbang |
| Tanda level | tiap 24 stud di kedua lajur, membesar ke arah jalan |
| Sambungan trotoar | tiap 10 stud |
| Ubin khusus | tiap 40 stud, bergeser satu pelat kalau ada lampu atau gerbang |
| Tepi trotoar | 0,7 stud, krem dengan garis amber; amber penuh sepanjang 10 stud di penyeberangan |
| Pagar fader | satu tiang tiap 6 stud, di sepanjang plot kosong |
| Taman piringan hitam | garis tengah 40 stud di plot kosong, 32 di plot pemain |
| Bukit | lima tingkat, garis tengah 74–163 stud |

**Kasir Music Store (D59):** meja di x 20, z 23,5 pada lahan toko, di samping pintu; jangkauan prompt 11 stud.
