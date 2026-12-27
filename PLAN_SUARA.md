# PLAN: Suara untuk seluruh game

Cabang: `game-sounds` (dari `m5-trading` 0d7395d, ditambah `case-openings` 888f6f9). Rujukan: GDD bagian 11. Permintaan pemilik, 27 Des 2026: suara penting, dan hampir seluruh game masih bisu.

## Keadaan sebelumnya
Hanya dua tempat berbunyi: gedung mendarat (satu suara bawaan Roblox) dan animasi buka kotak.

## Cara kerja
- **Semua suara dalam satu berkas** ("lembar suara"), seperti trek animasi buka kotak: satu unggahan, satu nomor. Dokumentasi Roblox tidak menjelaskan cara kerja `PlaybackRegion`, jadi tidak dipakai: suara mulai dari `TimePosition` dan dihentikan setelah panjangnya lewat, dengan jeda hening di antara suara.
- `src/shared/config/soundSheet.luau`: nomor aset dan letak setiap suara. Ditulis oleh alat, bukan tangan.
- `src/shared/config/sounds.luau`: keras, variasi nada, dan jarak antarbunyi. Ini yang disetel.
- `src/shared/sound/Cues.luau`: modul murni, dari kabar server ke nama suara.
- `src/client/world/Sfx.luau`: memutar suara, di layar atau di satu tempat di dunia.
- `src/client/controllers/SoundController.luau`: mendengarkan remote yang sudah ada dan semua tombol. Tidak ada remote baru.

## Daftar suara
| Kelompok | Nama |
|---|---|
| Layar | `click`, `toggle`, `wrong`, `warn`, `good`, `step` |
| Uang | `buy`, `sell`, `paid`, `reward`, `upgrade`, `hire`, `rare`, `robux` |
| Bangun | `rise`, `land`, `place`, `lift`, `leave` |
| Kabel | `grab`, `plug`, `unplug`, `ready` |
| Klien | `arrive`, `band`, `accept`, `session` |
| Lainnya | `ask`, `deal`, `teleport` |

## Langkah
1. Modul murni, pemutar, pengendali, dengan tes. Tanpa nomor aset semuanya diam dan bunyi lama tetap ada.
2. Contoh suara dari Stable Audio 3 Small SFX untuk didengar pemilik.
3. Semua suara, beberapa rekaman untuk yang sering terdengar; dipotong, disamakan kerasnya, disusun jadi satu lembar.
4. Hentakan, gembok, dan hembusan di trek buka kotak diganti; volume dinaikkan.
5. Unggah kedua berkas, isi nomornya, catat di `DECISIONS.md`.

**Status 27 Des 2026:** langkah 1 sampai 5 selesai (D70). Sudah dicoba di Studio (D70 nomor 7). Tersisa: mencoba di HP, lalu menyetel kerasnya menurut pemilik.

## Lisensi
Stability AI Community License. Untuk pemakaian komersial diminta mendaftar di stability.ai/license (pemilik). "Powered by Stability AI" dicantumkan di deskripsi game sebagai jaga-jaga, karena lisensinya tidak jelas untuk game yang hanya memakai hasilnya.

## Tidak termasuk
Musik latar, suara latihan band klien, dan tombol bisu (Roblox punya pengatur volume sendiri).
