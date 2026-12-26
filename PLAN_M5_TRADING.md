# PLAN: trading antar pemain (bagian dari M5)

Cabang: `m5-trading`, dari `m3-gedung-studio`. Permintaan pemilik, 26 Des 2026: "lanjutkan sistem trade antar player yang sudah disepakati". Kesepakatannya: `DECISIONS.md` D13, `GDD.md` 16.3, `ROADMAP.md` M5, `MAP.md` §3 (pos trading).

## Yang sudah disepakati
| Kesepakatan | Di game |
|---|---|
| Yang ditukar adalah alat dari band istimewa: alat dengan alat, atau alat dengan Cash. Tidak ada Robux. | Setiap sisi paling banyak 4 alat, ditambah Cash |
| Kelayakan dicek lewat `PolicyService` `IsPaidItemTradingAllowed` | Sebelum Roblox menjawab "boleh", pemain itu tidak bisa trade. Pemain lain hanya melihat "Can't trade now" |
| Transfer atomik: kedua sisi tersimpan bersama, atau tidak sama sekali | Lihat "Transfer" di bawah |
| Kedua simpanan dikunci selama trade | Kunci sesi ProfileStore, dan barangnya ditahan di simpanan |
| Konfirmasi dua langkah, batal bila isinya diubah | Ready, lalu halaman periksa, lalu Trade. Setiap perubahan menghapus Ready kedua pihak |
| Satu nomor seri hanya ada di satu simpanan | Dijaga transfernya, dan dites dengan gangguan acak |
| Log setiap trade | DataStore `Trades_v1`: id, kedua pemain, isi, Cash, waktu. 10 yang terakhir juga di simpanan pemain |
| Rate limit dan batas nilai per hari | 10 trade per hari, dan batas Cash yang diterima per hari |
| Tempat bertemu | Trading Post di taman tengah, dengan tombol Teleport |

## Yang saya putuskan sendiri (boleh diubah pemilik)
1. **Isi kotak Encore tidak bisa ditukar.** D13 hanya menyebut alat band, dan isi kotak berasal dari item acak berbayar.
2. **Kedua pihak harus memberi sesuatu.** Tidak ada hadiah satu arah, karena "kasih dulu, nanti kubayar" adalah penipuan yang paling umum.
3. **Cash hanya untuk membayar alat**, paling banyak 2 kali nilai katalognya. Nilainya mengikuti kemajuan penerima (`economy/Scale`), jadi pemain lama tidak bisa menguangkan pemain baru sampai studio terakhir.
4. **Baru bisa trade setelah bermain satu jam**, supaya akun kedua tidak dibuat hanya untuk mengumpulkan alat.
5. **Harga khusus alat pertama hanya sekali seumur simpanan.** Tanpa ini pemain bisa membeli alat pertama yang murah, menukarnya, lalu membeli "alat pertama" lagi.
6. **Alat dari menu Admin tidak bisa ditukar di game yang terbit**, karena nomornya bukan nomor asli. Di Studio boleh, untuk mencoba.
7. **Tidak bisa pindah kota selama trade sedang disimpan.** Tanpa ini Cash bernilai kota lama bisa terbawa ke kota baru.

Semua angkanya di `config/trade`.

## Transfer
Simpanan dua pemain adalah dua kunci DataStore yang berbeda, jadi tidak ada satu panggilan yang menulis keduanya.

1. **Tahan.** Barang dan Cash keluar dari koleksi kedua pemain dan masuk ke `trades.held` di simpanan masing-masing, beserta apa yang akan diterima. Ini terjadi tanpa jeda.
2. **Simpan.** Server menunggu sampai kedua simpanan yang berisi catatan itu benar-benar ada di DataStore. Gagal: barang dikembalikan.
3. **Putuskan.** Satu tulisan `UpdateAsync` ke `Trades_v1` dengan id trade. Siapa yang menulis pertama menentukan, dan tidak bisa diubah lagi.
4. **Bagikan.** Kedua pemain menerima barangnya, dan simpanannya ditulis lagi.

Kalau server mati atau pemain keluar di tengah jalan, `held` masih ada di simpanannya. Saat ia masuk lagi, server melihat ke `Trades_v1`: ada keputusan "done", ia menerima barangnya. Belum ada, server menulis "undone" dan barangnya kembali. Tidak ada urutan kejadian yang membuat alat menjadi dua atau hilang.

## Berkas
- Murni, dengan tes: `config/trade`, `trade/Offers` (tawar-menawar), `trade/Swap` (mengubah simpanan), simpanan versi 10.
- Server: `lib/TradeBook` (keputusan dan log), `lib/Policy` (pertanyaan ke Roblox, dipakai juga oleh `CaseService`), `lib/TradingPost`, `services/TradeService`.
- Klien: `ui/TradeView`, `controllers/TradeController`, tombol di jendela koleksi.
- Remote: `RequestTrade`, `TradeState`.

## Tes
- Aturan: setiap batas di atas, dan setiap perubahan menghapus persetujuan.
- Transfer di atas ProfileStore asli dengan DataStore tiruan: keluar di setiap langkah, server mati di setiap langkah, DataStore mati, jawaban hilang, dua server sekaligus, dan urutan acak. Setelah setiap kejadian, setiap nomor seri ada tepat satu, dan jumlah Cash tidak berubah.
- Remote: isi aneh dan banjir permintaan.

## Mencobanya di Studio
Trade butuh dua pemain. Studio bisa menjalankan keduanya di satu komputer (create.roblox.com/docs, `studio/testing-modes`).

1. Di menu mode uji di sebelah tombol **Play**, pilih **Server & Clients** dengan 2 klien, lalu tekan **Play**. Muncul tiga jendela: satu server dan dua pemain.
2. Di kedua jendela pemain: pilih plot, tekan **Admin** (mahkota), lalu **Get** di baris **Band gear**. Nomor alatnya berbeda untuk tiap pemain.
3. Pemain pertama: **Teleport**, **Trading Post**, tekan E di meja, lalu **Ask** di nama pemain kedua.
4. Pemain kedua: tekan **Trade** di kartu yang muncul di bawah layar.
5. Keduanya menaruh alat, tekan **Ready**, periksa, lalu **Trade**.
6. Coba juga: ubah isi setelah yang lain Ready, tekan **Go back**, tutup di tengah jalan, dan tekan **No**.
7. Selesai: tekan **End Session**.

Tanpa "Enable Studio Access to API Services" semuanya jalan dari memori. Yang tidak bisa dilihat di situ: lamanya menyimpan di DataStore sungguhan, dan jawaban `PolicyService`.

## Tidak termasuk
Leaderboard koleksi, trade antar server, dan pasar jual beli otomatis.
