# REVISI 8: animasi buka kotak langsung sebagai 3D di Roblox

Permintaan pemilik, 26 Des 2026: "saya mau animasi gacha tersebut sudah berasal dari blender yang diterapkan langsung di roblox studio. jadi bukan dalam bentuk video". Menggantikan pemutar video dari Revisi 7 (D65). Keputusannya di D67.

Aturan sama dengan `REVISI_1.md`: tanpa uji coba di Studio, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta. Cabang: `case-openings`.

## Rancangan

| # | Poin | Isi |
|---|---|---|
| 1 | Sumbernya Blender | Skrip adegan yang sama dengan film D64 dijalankan lagi di Blender. Setiap benda ditulis sebagai Part Roblox, dan setiap gerak, kamera, lampu, serta warna sebagai data. Tidak ada yang digambar ulang dengan tangan. |
| 2 | Tanpa unggahan | Semuanya berupa Part biasa dan efek bawaan Roblox. Tidak ada video, tidak ada biaya, tidak ada langkah manual. |
| 3 | Main di layar pemain | Klien membangun panggungnya jauh di atas kota, mengambil alih kamera, memutar datanya, lalu membersihkan semuanya. Server tidak berubah: isi kotak tetap ditentukan `PurchaseService`. |
| 4 | Tanpa bocoran | Bagian sebelum gembok memilih ada di satu berkas per kotak, dipakai bersama oleh Legend dan Mythic. |
| 5 | Selalu ada jalan lain | Kalau ada yang gagal, atau pemain memilih "kurangi gerakan", animasi lama yang tampil. |
| 6 | Ringan | Benda yang bergerak bersama dipindahkan sekaligus. Part dipakai ulang begitu bendanya hilang. |
| 7 | Kata-kata dan Skip | Sama dengan Revisi 7: hanya tombol Skip yang melewatkan, dan nama alatnya muncul di pita bawah. |

## Berkas
- Blender (`art/blender/encore/openings`): `game.py`, `to_game.py`, `to_luau.py`, `play_all.sh`. Cara memakainya di `README.md` folder itu.
- Data: `src/shared/cases/scenes/`, satu berkas untuk panggung, enam untuk kotak, dua belas untuk isinya.
- Murni, dengan tes: `cases/Reel` (membaca data dan menghitung posisi pada satu saat), `config/caseScenes`.
- Klien: `world/CaseScene` (pemutar), `world/CaseSet` (panggung), `world/CaseEvents` (percikan, confetti, api, aura, penonton), `world/CaseSound`, `ui/CaseView`, `controllers/CaseController`.
- Tes: `tests/CaseScenes.spec`. Gambar tanpa Studio: `tools/openings.luau`, `tools/openings.py`, `tools/openings_sheet.py`.
- Dihapus: `ui/CaseFilm`, `cases/Films`, `config/caseFilms`, `tests/CaseFilms.spec`.

## Yang ditemukan sambil mengerjakan
- Benda yang diam di bagian awal dan pindah di bagian akhir sempat bergeser pelan selama lima detik pertama, jadi isi kotaknya bisa ditebak. Tes kebocoran menangkapnya; sekarang setiap bagian ditahan sampai frame terakhirnya.
- Lampu yang letaknya sangat dekat dengan benda menerangi tirai lima kali terlalu kuat, karena cahaya di Roblox berkurang dengan cara lain. Sekarang kekuatan dan jangkauannya dicocokkan di dua belas titik sekaligus.
- Blender tidak menghitung ulang letak benda yang sedang tersembunyi, jadi aura di panggung akhir sempat bergeser.
- Putaran benda ditulis dengan tiga angka, dan yang keempat dihitung ulang. Untuk benda yang terbalik 180 derajat hitungan itu meleset dua derajat: lantai penonton miring sampai 2,4 stud di tepinya. Angka keempat sekarang ikut ditulis. Model lama di `cases/Art` memakai cara yang sama, tetapi di sana selisihnya paling banyak seperempat stud, jadi dibiarkan.
- Kayu kotak gitar menyerap lebih banyak merah dari lampu gembok daripada di film, sehingga Stormsplit berkedip merah tepat di batas tiga kali per detik. Lampu merah itu sekarang 70 persen.
- Di luar panggung ada langit kota yang terang. Dinding hitamnya diperiksa dengan sinar dari setiap kamera, dari layar tablet sampai layar yang sangat lebar: tidak ada celah. Sekarang ada tesnya.

## Yang harus dicoba di Studio
1. Play, pilih satu plot, tekan **Admin** (mahkota), buka **Passes and products**, lalu tekan **Get** di **Guitar Case**. Adegannya harus mulai dalam satu dua detik.
2. Lihat terang gelapnya. Kalau tidak pas, kirim tangkapan layar ke Claude: cukup dua angka yang diubah.
3. Buka keenam kotak sampai habis. Alat di adegan harus sama dengan nama yang muncul.
4. Tekan **Skip** di tengah adegan: gambar terakhir dan namanya langsung muncul.
5. Tekan **Keep it**: kamera, cahaya kota, dan semua tombol harus kembali seperti semula.
6. Ulangi dengan ukuran layar HP, dan perhatikan apakah geraknya tersendat.
