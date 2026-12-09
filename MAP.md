# MAP — Rencana desain peta

Status: v0.1, 2026-12-09. Keputusan: `DECISIONS.md` D21. Rujukan: GDD 5 (studio), 6 (kota), 16 (band istimewa, pajangan, trading), ART.md.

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

## 2. Tata letak satu plot (nilai awal)
| Zona | Isi | Ukuran awal (stud) |
|---|---|---|
| Fasad depan | papan nama studio, pintu masuk klien, tier fasad mengikuti studio tertinggi | lebar plot |
| **Area pajangan** | 6 slot `SM_Display_Pedestal` menghadap jalan, ditambah satu slot khusus Mythical (pajangan "Kolam Pasang", D18) | ±40 × 16 |
| Lobi / resepsionis | antrean klien, papan kebutuhan klien | ±24 × 16 |
| Studio 1–5 | Garage Booth → Pro Studio (GDD 5.2); studio terbuka bertahap, ukurannya membesar per tahap | 16×16 (S1) sampai 32×28 (S5) |
| Gudang / toko | titik beli alat (M1) | ±12 × 12 |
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
| Papan leaderboard | pendapatan mingguan, "Koleksi dengan valuasi tertinggi" (GDD 16.4) | M5 |
| Pos trading | tempat bertemu untuk trading (GDD 16.3) | M5 (sediakan lahannya sekarang) |
| Panggung kedatangan band istimewa | momen dramatis saat band Rare/Epic/Legendary/Mythical datang (efek per grade, D17) | M3 (sediakan lahannya sekarang) |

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

## 7. Plot bertingkat: gedung studio 5 lantai (D23)

Revisi tata letak plot dari D22 §1–4. Model server, jalan, dan area bersama (D22 §5) tetap. Ukuran plot boleh menyusut; jarak antarplot dan lebar server disesuaikan ulang di denah.

### 7.1 Konsep
- Setiap plot adalah **gedung studio yang tumbuh ke atas**. Satu lantai = satu studio (GDD 5.2):
  - L1 Garage Booth (lantai dasar, bersama lobi dan toko);
  - L2 Practice Room;
  - L3 Band Room;
  - L4 Recording Studio;
  - L5 Pro Studio.
- Progres terlihat dari jalan: gedung pemain baru pendek, gedung pemain lama menjulang. Ini menjadi identitas visual game di thumbnail.
- Lantai yang belum dibeli tampil sebagai **rangka perancah + spanduk harga** di atas lantai teratas yang sudah dimiliki. Fungsinya sama dengan lahan berpagar di D22, tetapi vertikal.

### 7.2 Arah visual ("keren", tetap low-poly dan terbaca di HP)
- **Fasad berlapis waktu:** setiap lantai memakai bahan sesuai tier studionya. Dari bawah ke atas:
  - L1 bata garasi dan pintu gulung;
  - L2 plester dicat;
  - L3 panel logam dengan aksen krom;
  - L4 kaca dengan strip LED;
  - L5 kaca penuh dengan neon dan papan nama menyala.
  
  Gedung terlihat seperti sejarah perjalanan pemain. Tier per lantai mengikuti ART.md §2.1.
- **Lift kaca di luar gedung** sebagai elemen ikonik. Lift terlihat dari jalan, dan lampunya menyala di lantai tempat sesi sedang berjalan.
- **Atap:** papan nama studio besar yang menyala. Di L5 ada teras atap dengan dekorasi (lampu panggung, antena siaran). Atap juga menjadi titik tertinggi siluet.
- **Lantai dasar menghadap jalan:** etalase pajangan alat istimewa (6 pedestal + slot Mythical "Kolam Pasang", D18), menyatu dengan lobi berdinding kaca. Pemain yang lewat melihat koleksi di balik kaca.
- **Tanda sesi aktif:** jendela lantai yang sedang dipakai klien berpendar sesuai skor sinyal. Efek ini sejalan dengan kabel yang menyala (D8).
- **Uji siluet gedung:** gedung 1, 3, dan 5 lantai, hitam polos dari seberang jalan, harus terbedakan jelas.

### 7.3 Navigasi dan kamera
- **Lift** (ProximityPrompt) dan **tangga** di inti gedung. UI juga punya tombol lantai untuk pindah instan di dalam plot sendiri.
  - Target: dari spawn ke L5 kurang dari 10 detik tanpa teleport.
- **Kamera potong lantai:** lantai di atas lantai aktif disembunyikan atau dibuat transparan, dan dinding yang menghadap kamera memudar (D22 §4). Satu studio penuh harus terlihat di layar HP.
- Klien NPC naik lift ke lantai studio pesanannya.
- Band istimewa datang di panggung bersama, lalu diantar van ke lobi plot (D22).

### 7.4 Ukuran awal (disetel di denah)
| Hal | Nilai awal (stud) |
|---|---|
| Tapak gedung | ±56 × 48 (S5 32 × 28 + inti lift/tangga + koridor) |
| Tinggi lantai | 16; L5 boleh 24 (plafon tinggi + teras atap) |
| Inti lift + tangga | ±12 × 16 |
| Koridor dan pintu | lebar 8 (D22 §2) |
| Halaman depan (pajangan) | lebar gedung × 16–20 |
| Batas tinggi gedung | perkiraan ±96 (5 lantai + atap). Dicek terhadap kamera dan jarak pandang server. |

### 7.5 Hasil yang diminta dari ART2D
1. **Denah per lantai** L1–L5, top-down, grid 4 stud: studio, inti lift/tangga, koridor, pintu, jendela, dan untuk L1 juga lobi, toko, etalase, dan spawn.
2. **Potongan samping** gedung: tinggi lantai, lift, tangga, atap.
3. **Tampak depan dan 3/4 gedung** dalam 3 tahap pertumbuhan: 1 lantai (+ perancah), 3 lantai, 5 lantai penuh. Masing-masing dalam keadaan siang dan malam (neon).
4. **Lembar fasad per lantai** (bahan, aksen, glow per tier), memakai palet yang sudah disetujui (ART §2, D17; tanpa warna port).
5. **Diagram kamera potong lantai** untuk HP: apa yang terlihat saat pemain di L1, L3, dan L5.
6. **Uji siluet gedung** 1/3/5 lantai.
7. **Denah server yang diperbarui** dengan tapak plot baru, dan tabel ukuran baru untuk config greybox.

Gerbang persetujuan pemilik:
- P1: konsep visual gedung (hasil 3 + 4, satu tahap dulu);
- P2: denah per lantai + potongan (hasil 1 + 2 + 5);
- P3: set lengkap + denah server baru (hasil 3 lengkap + 6 + 7). Tabel ukuran dicatat sebagai keputusan baru.
