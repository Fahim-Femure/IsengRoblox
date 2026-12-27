# REVISI 10: sisa audit yang belum dikerjakan

Permintaan pemilik, 27 Des 2026: "kerjakan yang belum dikerjakan, lakukan sembari sesi lain sedang berjalan. usahakan tidak bertabrakan."

Sisanya di `AUDIT_PEMAIN.md`: B1 dan C14 (musik dan suara), E1 (isi baru per kota), E2 (klien langganan, papan peringkat, lencana), ditambah dua jeda panjang dari D69 (Band Room dan Recording Studio).

## Supaya tidak bertabrakan
- Cabang `revisi-10` dari `ff61988`, di folder kerjanya sendiri. Folder yang dibaca Studio (`revisi-9`) tidak disentuh sampai selesai.
- **B1 dan C14 tetap di sesi suara** (`game-sounds`). Tidak ada file suara yang diubah di sini.
- Tidak ada unggahan ke Roblox, tidak ada yang di-push sebelum diminta.

## Rancangan

| Nomor | Isi |
|---|---|
| E2a | **Klien langganan** (GDD 4.3). Orang yang pulang dengan sesi bagus diingat. Setelah 3, 8, dan 20 sesi bagus ia jadi Regular, Friend, lalu Superfan, dan membayar 10, 20, 30 persen lebih. Orang yang dikenal datang lebih sering. Pindah kota memulai dari awal: orang-orangnya tinggal di kota lama. |
| E1 | **Setiap kota punya klien sendiri dan alat musik sendiri** (GDD 6). Alatnya dijual di Music Store, hanya untuk pemain yang ada di kota itu; pemain lain melihatnya dengan nama kotanya. Rock: organ. Jazz: vibraphone. Electro: theremin. Pop: keytar. Modelnya dibuat dari Part, tanpa unggahan. |
| E2b | **Pencapaian**, di jendela Quests. Setiap pencapaian bisa disambung ke lencana Roblox dengan mengisi satu nomor; selama kosong, tidak ada panggilan ke Roblox. |
| E2c | **Papan peringkat** di taman tengah (GDD 16.4): nilai koleksi tertinggi, dan sesi terbanyak minggu ini. Tidak memengaruhi permainan. |
| D69.5 | **Jeda ruang**: Band Room dan Recording Studio lebih cepat terisi setelah dibangun. |

Simpanan naik ke versi 11 (klien langganan dan pencapaian). Simpanan lama tetap terbuka.

## Hasil
Selesai 27 Des 2026 di `revisi-10`, satu commit per poin. Suara terbaru dari `game-sounds` sudah digabungkan ke sini. Alasan dan angkanya di D71.

| | Sebelum | Sesudah |
|---|---|---|
| Band Room terisi setelah dibangun | 10 menit | 7 menit |
| Recording Studio terisi setelah dibangun | 13 menit | 4 menit |
| Kota pertama selesai | menit 116 | menit 112 |

### Yang dicoba di Studio
Di jendela Studio kedua dengan berkas terpisah, supaya Studio yang dipakai sesi suara tidak terganggu:
- Pindah ke Jazz City, membeli vibraphone (keytar ditolak dengan pesan), menaruhnya, dan satu sesi Vibes Duo sampai mulai bermain.
- Pil "Regular" dan bayaran 10 persen lebih di daftar klien (dengan syarat yang dipersingkat hanya di berkas uji).
- Jendela Achievements, papan peringkat dengan nama pemain, dan bagian City Specials di toko, juga di layar HP tiruan.
- Tidak ada error dari game di Output.

**Belum dicoba:** papan peringkat dengan DataStore sungguhan, lencana, HP sungguhan, dan tampilan dengan model orang yang diimpor.

### Yang perlu dilihat pemilik
1. Keempat alat musik kota: Music Store, baris paling belakang di Instrument Hall.
2. Kaset papan peringkat di taman, di seberang Trading Post.
3. `PANDUAN_LENCANA.md`, kalau mau lencana di profil Roblox pemain.
