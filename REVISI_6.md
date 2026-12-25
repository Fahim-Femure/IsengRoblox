# REVISI 6: inventory, beli beberapa, dan atap

Permintaan pemilik, 25 Des 2026: menata ruangan masih sangat repot; buat inventory yang menyimpan alat, dibagi per bagian (alat musik, speaker, mixer, dan lainnya); di Music Store bisa memilih beli berapa; dan tombol untuk memakai atap atau tidak.

Aturan sama dengan `REVISI_1.md`: tanpa uji coba di Studio, tes otomatis dan gambar offline sebelum tiap commit, tidak di-push sebelum diminta. Cabang: `m3-gedung-studio`. Keputusannya di D63.

## Yang repot sekarang
Untuk tiap alat: buka daftar panjang menurut abjad, tekan Place, tampilan pindah, taruh, lalu daftar menutupi layar lagi. Tiga mikrofon berarti tiga kali. "Set up everything" hanya ada sebelum klien pertama.

## Rancangan

| # | Poin | Isi |
|---|---|---|
| 1 | Beli beberapa | Tombol kurang dan tambah, 1 sampai 20. Di kartu satu barang, dan satu untuk seluruh daftar. Harga di tombol Buy adalah harga semuanya; tiap salinan tetap lebih mahal dari yang sebelumnya. Kabel premium tetap sekali beli. |
| 2 | Inventory | Rak di bawah layar, ruangan tetap terlihat. Tab: semua, alat musik, mikrofon, mixer dan ampli, speaker, kabel dan listrik, dekorasi, dan yang sudah terpasang di ruangan ini. Barang yang sama ditumpuk dengan jumlahnya. |
| 3 | Menaruh | Tekan barang, taruh. Kalau masih ada yang sama, salinan berikutnya langsung di tangan, di samping yang tadi. |
| 4 | Place all | Menaruh semua isi tab yang terbuka di studio ini, rapi dan dengan jarak untuk pemain band. Bisa kapan saja, bukan hanya di awal. |
| 5 | Atap | Tombol di samping Wire. Berlaku untuk semua studio milik pemain, di layarnya sendiri, dan tersimpan. |

## Berkas
- Murni, dengan tes: `economy/Economy` (`itemsCost`), `store/Store` (jumlah), `studio/Stock` (bagian dan tumpukan), `studio/Arrange` (tempat otomatis), `game/Actions` (`buy` dengan jumlah, `placeAll`, `setRoof`), `save/Schema` versi 9.
- Server: `ShopService` (`RequestBuy` dengan jumlah, `RequestPlaceAll`), `BuildService` (`RequestRoof`).
- Klien: `ui/InventoryView`, `controllers/InventoryController`, `PlacementController`, `StoreView`, `StoreController`, `HudView`, `HudController`, `world/Roofs`, `HouseController`, `tutorial/Guide`.

## Yang ditemukan sambil mengerjakan
- Atap yang tidak terlihat masih menangkap ketukan, jadi alat di tampilan Wire tidak bisa diketuk. Diperbaiki di `world/Roofs`.
- Menaruh 56 alat di ruangan penuh awalnya butuh 1,4 detik di server. Sekarang 0,05 detik.

## Yang harus dicoba di Studio
1. Beli 3 mikrofon sekaligus di Music Store, dari kartu dan dari daftar kasir.
2. Tekan **Inventory**, buka tab Mics, taruh ketiganya berturut-turut.
3. Tekan **Place all** di studio kosong, lalu lihat apakah klien bisa berjalan ke tempatnya.
4. Di tampilan Wire, ketuk satu alat: pilihan "Move or turn" dan "Put away" harus muncul.
5. Tekan **Roof on** di samping Wire, lalu lihat studio dari luar dan dari dalam.
6. Ulangi 2 sampai 5 di HP atau dengan ukuran layar HP.
