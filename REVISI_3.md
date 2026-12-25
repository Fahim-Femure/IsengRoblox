# REVISI 3 — permintaan pemilik, 25 Des 2026 (sore)

Aturan sama dengan `REVISI_1.md`: **tanpa uji coba di Studio**, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta.

- [x] 1. Jarak lantai ke plafon studio lebih tinggi.
- [x] 2. Klien dengan grade lebih tinggi otomatis mendapat studio yang lebih baik.
- [x] 3. Notifikasi bayaran pindah ke atas NPC; pesan lain yang tidak perlu dibuang.
- [x] 4. Band besar memberi reputasi sedikit lebih banyak.
- [ ] 5. **Menunggu:** lebih banyak pilihan upgrade alat musik. Pemilik meminta sesi lain membuat desainnya dulu. Jangan dikerjakan sebelum desainnya ada.
- [x] 6. Toko Robux menampilkan harga dan gambar.
- [x] 7. Kotak gacha untuk Robux dengan alat Legend dan Mythic, dan panggung berisi patung pemainnya. Desain: Figma, halaman "Gacha Box (Robux)".
- [x] 8. D55 dan D56 di `DECISIONS.md`, HANDOFF, MAP, `PANDUAN_ROBUX.md`.

## Hasil

| Poin | Yang berubah |
|---|---|
| 1 | Tinggi ruang 10 stud menjadi 15 (Garage, Practice), 17 (Band), 18 (Recording), dan 20 (Pro). Pintu 7,4 menjadi 9,4. Ada jendela kedua di dekat plafon. |
| 2 | Seluruh antrean dilihat bersamaan (`clients/Assign.plan`), dan server yang memutuskan. Band istimewa menahan studio terbaiknya paling lama 90 detik. Daftar klien menyebut tujuannya, dan alat yang kurang di studio yang lebih baik. |
| 3 | Klien yang pulang membawa "+1.25K" dan perubahan reputasi di atas kepalanya selama 4 detik (`world/PayText`). Petunjuk muncul paling banyak dua kali. |
| 4 | Band berisi 3 orang atau lebih +1. Rare +2, Epic +3, Legendary +5, Mythical +8. Sesi yang biasa saja separuhnya, sesi buruk tidak berubah. |
| 6 | Jendela toko sendiri dengan tab dan kartu bergambar (`ui/ShopView`). Harga diambil dari Roblox; sebelum ada id, admin melihat harga rencana. |
| 7 | Enam kotak, dua belas alat, dua belas patung, dua belas aura, satu panggung. Semuanya dari Part biasa, jadi tidak ada yang perlu diunggah. |

Angka dari `tools/pace` (120 menit, dengan staf): Band Room menit 34, Recording Studio menit 80, sama seperti sebelumnya. Reputasi setelah dua jam naik sekitar sepersepuluh.

**Belum dicoba di Studio atau HP.** Yang paling perlu dilihat pemilik ada di akhir D55 dan D56.
