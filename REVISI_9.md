# REVISI 9: temuan audit, lalu kenyamanan pemain

Permintaan pemilik, 27 Des 2026: "setelah semua audit selesai, lakukan revisi pada bagian yang belum sempurna. lalu, jika masih ada token lebih, lakukan upgrade pada bagian yang butuh di upgrade untuk meningkatkan kenyamanan terhadap player ... (saya mengikuti saranmu) ... jangan lakukan perubahan yang menyebabkan kerusakan."

Temuannya ada di `AUDIT_PEMAIN.md`; nomor di bawah mengikuti nomor di sana. Cabang: `revisi-9`, dari `m5-trading`. Satu commit per poin, tidak di-push sebelum diminta. Berbeda dari Revisi 1 sampai 8, pemilik kali ini meminta uji di Studio, jadi setiap poin yang terlihat pemain dicoba lagi di sana.

## Aturan kerja revisi ini
- Tidak ada unggahan ke Roblox, tidak ada pengaturan yang diubah, tidak ada yang diterbitkan.
- Simpanan lama tetap bisa dibuka. Skema hanya berubah kalau benar-benar perlu.
- Kalau angka ekonomi berubah, `tools/pace` dijalankan lagi dan hasilnya dicatat.

## Rancangan

| Nomor | Isi |
|---|---|
| A1 | Server tidak lagi mengukur jarak karakter ke colokan. Yang dicek tetap: colokannya ada, di plot pemain itu sendiri, dan aturan kabel. Kabel yang ditolak selalu memberi pesan. |
| A2 | Dengan mouse, barang ditaruh dengan klik; tombol Place hanya untuk layar sentuh. Penunjuk tutorial ada di tanahnya, dan kalimatnya tampil. |
| B3, C13 | Modul murni `studio/Needs`: alat apa yang masih kurang di sebuah ruang untuk klien yang dituju ruang itu. Dipakai HUD ("Fill the Practice Room"), daftar klien, dan tanda "Needed" di toko. |
| B4 | Hasil sesi di atas kepala klien, dengan saran paling banyak dua kali. Kotak klien menulis sinyal dan Comfort. |
| B5 | Bayaran di daftar selalu untuk ruang yang dituju, sibuk atau tidak. |
| C1 | Di HP kamera Wire mendekat ke dua alat kabel berikutnya, dan kotak yang tidak perlu menyingkir. |
| C2, C10 | Panel toko mulai di bawah bar atas dan membawa dompetnya sendiri. Pesan tidak lagi di belakang tombol Browse. |
| C3 | Satu jendela pada satu waktu. |
| C5, C6, C8 | Bar kabel hanya di dekat studio. Tab studio muat semua. Tab dan kotak selalu sependapat. |
| C7, C11, C12, C15, C16 | Teks utuh, tanpa kedip, rak berurutan, harga terlihat di HP, kata yang sama dengan tombolnya. |
| C9 | Kabel Premium langsung berlaku untuk semua kabel yang sudah terpasang. |
| D1, D2, D3, D7 | Jendela toko tidak lagi memakai bahan Glass, papan Cashier punya ikon dan lebih tinggi, papan pendapatan di depan dinding. |
| D4, D5, D6 | Nama pemain band tidak menumpuk nama alat, duo datang berdua, dan "Set up" memperlihatkan ruangannya. |
| E3, E4 | Daftar KEEP lengkap. Tanpa suara di speaker, sesi tidak bisa dimulai. |

Upgrade sesudahnya, kalau masih sempat: musik dan suasana saat sesi, suara kecil untuk ketukan dan uang (memakai suara bawaan Roblox), dan menjual alat.

## Hasil
Selesai 27 Des 2026 dalam dua belas commit di `revisi-9`, ditambah dua commit dokumen. Dari 35 temuan: 30 selesai, 2 sebagian (B2, C14), 3 belum (B1, E1, E2). Status per nomor ada di `AUDIT_PEMAIN.md`, alasannya di D69. 852 tes lulus.

### Yang ditambahkan di luar temuan audit
| Upgrade | Isi |
|---|---|
| Satu tombol untuk satu putaran | Kotak di atas layar: **Accept**, lalu **Start session**, lalu klien berikutnya, juga untuk studio lain. Tanpa membuka daftar dan tanpa pindah tempat. |
| Tujuan berikutnya yang benar | "Fill the Practice Room", lalu "Hire a Technician", lalu ruang berikutnya. Tombolnya membawa ke toko, membeli semuanya, pulang, dan menaruhnya. |
| Not musik saat sesi | Naik dari pemain dan speaker, sewarna kabelnya. Makin bagus sinyalnya, makin banyak. |
| Quest sejak studio pertama | Memotong masa paling sepi di awal: Practice Room terisi menit 11, dulu menit 18. |
| Jual alat | Tombol **Sell** di Inventory, separuh harga. |
| Daftar setinggi isinya | Dua baris tidak lagi menutupi hampir seluruh layar. |

### Yang dicoba di Studio
- Pemain baru di PC (1366 × 768): dari memilih plot sampai bayaran pertama, dengan klik dan tarikan sungguhan. Kelima kabel masuk.
- Layar HP tiruan (800 × 360): membangun, menata, menarik kabel, mengisi ruang kedua.
- Dua pemain: dua plot, undangan, dan meja trade.
- Akhir game, dicapai dengan menu Admin: kelima studio dengan karyawan dan band istimewa, 60 gambar per detik di PC, lalu pindah kota.
- Tidak ada error dari game di Output.

**Belum dicoba:** HP sungguhan, simpan dan muat (API Studio mati), pembelian Robux, dan lebih dari dua pemain.

### Yang perlu dilihat pemilik
1. Main sebagai pemain baru, sampai Practice Room terisi. Apakah kotak di atas layar terasa membantu, atau terlalu ramai?
2. Not musiknya: cukup, kurang, atau mengganggu?
3. Coba di HP sungguhan, terutama menarik kabel.

