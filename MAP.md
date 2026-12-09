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
