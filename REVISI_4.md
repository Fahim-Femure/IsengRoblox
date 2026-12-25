# REVISI 4 — permintaan pemilik, 25 Des 2026 (malam)

Aturan sama dengan `REVISI_1.md`: **tanpa uji coba di Studio**, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta.

- [x] 1. Uang di atas tidak lagi berhenti di 1Qa.
- [x] 2. Font papan seperti "Green Room" diganti yang lebih profesional.
- [x] 3. Manfaat saat membeli atau upgrade menjadi teks yang paling menonjol.
- [x] 4. Case keluar dari toko Robux dan punya tempat sendiri di tengah peta.
- [x] 5. Tombol Music Store menjadi tombol Teleport: Home, Encore cases, Music Store.
- [x] 6. Setiap studio lebih luas.
- [x] 7. Setiap alat musik dan setiap level studio punya pengali Cash sendiri.
- [x] 8. Klik kanan membatalkan kabel yang sedang dipegang.
- [x] 9. Ikon baru dari Figma (halaman "Ikon Game") dipasang.
- [x] 10. Alat musik baru dari Figma (halaman "Alat Musik Cash") dipasang. Ini juga menutup poin 5 di `REVISI_3.md`.

## Hasil

| Poin | Yang berubah |
|---|---|
| 1 | Singkatan uang sampai `Vg` (10 pangkat 63). Di atas itu tertulis "Endless". |
| 2 | Papan memakai Montserrat Bold, layar memakai Titillium Web. Font tulisan tangan dibuang dari semua tempat. |
| 3 | Plat terang dengan huruf besar (`client/ui/Gain`): emas untuk Cash, ungu untuk reputasi, hijau untuk yang lain. Ada di kartu toko, daftar bangun, staf, gaya, bonus kota, toko Robux, dan daftar alat. |
| 4 | Jalan menjadi bulevar dengan taman di tengahnya. Encore Hall berdiri tepat di pusat peta: enam podium, satu untuk setiap case. Tekan E di podium untuk melihat isi, peluang, dan harganya. Panggung sendiri juga bisa diatur dari panggungnya. |
| 5 | Daftar bergambar dengan tiga tempat, dan tanda "You are here". Tutorial ikut menunjuk tombol yang baru. |
| 6 | Garage 24 × 24 menjadi 36 × 32, sampai Pro 48 × 36 menjadi 72 × 52. Plot menjadi 400 × 176. Alat di simpanan lama tetap di tempatnya. |
| 7 | Setiap alat menambah 2% sampai 50% bayaran klien yang memainkannya. Level studio mengalikan ×1, ×5, ×40, ×600, dan ×10.000. |
| 9 | 40 stiker dan 24 simbol. Stiker dibuat dari Part, jadi tidak ada yang diunggah. |
| 10 | 50 alat, 11 jenis, lima level, 1,6K sampai 150M Cash. Dijual di Instrument Hall, gedung baru di belakang Music Store. Saksofon dan biola mendapat klien sendiri: Sax Trio dan String Duo. |

Angka dari `tools/pace` (120 menit, dengan staf): Band Room menit 34, sebelumnya menit 35.

**Belum dicoba di Studio atau HP.** Yang paling perlu dilihat pemilik ada di akhir D57.
