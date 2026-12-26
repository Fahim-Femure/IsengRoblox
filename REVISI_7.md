# REVISI 7: film buka kotak di dalam game

> **Digantikan `REVISI_8.md` (26 Des 2026).** Pemilik tidak mau animasinya berupa video. Pemutar video dan unggahan 2.000 Robux sudah tidak ada; yang tetap berlaku dari sini hanya tombol Skip, kata-kata di akhir, dan menunggu jendela Roblox.

Permintaan pemilik, 25 Des 2026: terapkan animasi buka kotak Encore (D64) ke dalam game.

Aturan sama dengan `REVISI_1.md`: tanpa uji coba di Studio, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta. Cabang: `case-openings`, di atas `m3-gedung-studio`. Keputusannya di D65.

## Yang harus dilakukan pemilik
Video hanya bisa diunggah oleh pemilik dan berharga 2.000 Robux (sekali untuk kedua belas film). Langkahnya di `PANDUAN_ROBUX.md` bagian 7. Selama nomornya di `config/caseFilms.luau` masih 0, kotak terbuka dengan animasi lama.

## Rancangan

| # | Poin | Isi |
|---|---|---|
| 1 | Satu video | Kedua belas film ada dalam satu video, tiap film mulai di kelipatan 14 detik. Game melompat ke film yang sesuai dengan isi kotak yang sudah ditentukan server. |
| 2 | Tanpa bocoran | Layar hitam dan tanpa suara sampai posisi video benar-benar di dalam film yang tepat. Video dihentikan sebelum film berikutnya. |
| 3 | Dimuat lebih awal | Sejak pemain membuka jendela kotak. Dilepas lagi 30 detik setelah jendela itu tertutup, karena video memakan memori. |
| 4 | Selalu ada jalan lain | Kalau video belum ada, tidak termuat dalam 4 detik, atau macet, animasi lama yang tampil. Pemain dengan pengaturan "kurangi gerakan" juga mendapat animasi lama. |
| 5 | Skip | Tombol di kanan atas. Ketukan di tempat lain tidak melewatkan apa pun, karena kotaknya dibayar. |
| 6 | Jendela Roblox | Sesudah membeli, Roblox menampilkan jendelanya sendiri di atas segalanya. Pembukaan baru mulai setelah jendela itu hilang, paling lama ditunggu 6 detik. |
| 7 | Kata-kata | Rating, nama, siapa yang memainkannya, dan bonusnya muncul 1,2 detik sebelum film selesai, di pita bawah layar. Gambar terakhir tetap di belakangnya sampai tombolnya ditekan. |

## Berkas
- Murni, dengan tes: `config/caseFilms`, `cases/Films`.
- Klien: `ui/CaseFilm` (pemutar), `ui/CaseView` (kata-kata, Skip, dan animasi lama), `controllers/CaseController`.
- Tes: `tests/CaseFilms.spec`. Gambar: `tools/screen` (`encorefilmrun`, `encorefilmend`).

Server tidak berubah: isi kotak tetap ditentukan `PurchaseService`, dan film hanya menampilkannya.

## Yang ditemukan sambil mengerjakan
- Pemutar yang meminta lompatan di setiap langkah tidak pernah sampai kalau lompatannya butuh waktu. Sekarang ia menunggu satu detik sebelum meminta lagi.
- Menutup jendela kotak sesaat sebelum pembelian selesai bisa membuang layar film tepat saat alatnya ditampilkan. Sekarang layar yang sedang dipakai tidak pernah dilepas.
- `IgnoreGuiInset` berhenti di tepi poni kamera HP, jadi game akan terlihat di samping film. Layar hitamnya sekarang memakai `ScreenInsets.None`, seperti yang dianjurkan dokumentasi untuk latar penuh.
- Satu tes lama (`Assembly.spec`, studio yang dirakit) kadang gagal di komputer yang sibuk, karena memakai jam sungguhan: 11 dari 80 kali di bawah beban. Jamnya sekarang ditahan, dan gagalnya 0 dari 80. Kode gamenya tidak berubah.
- `tools/screen` tidak menggambar gradasi, jadi pita gelap di bawah layar tampak hitam pekat. Sekarang digambar.

## Yang harus dicoba di Studio setelah videonya diunggah
1. Sebagai admin: Teleport ke **Encore cases**, tekan E di podium, lalu buka satu kotak. Filmnya harus mulai dalam satu dua detik, dengan suara.
2. Buka keenam kotak sampai habis: film harus cocok dengan alat yang didapat.
3. Tekan **Skip** di tengah film.
4. Tunggu sampai habis: gambar terakhir tetap diam, kata-katanya terbaca, dan tombolnya menutup layar.
5. Ulangi di HP atau dengan ukuran layar HP.
