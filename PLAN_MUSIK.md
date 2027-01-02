# PLAN: musik saat band bermain, dan tombol bisu

Cabang: `session-music`, dari `band-redesign`. Rujukan: `AUDIT_PEMAIN.md` B1, B2, C14, dan `PLAN_SUARA.md` ("tidak termasuk": musik dan tombol bisu).

## Tujuan
Game ini tentang studio musik, tetapi sesi band sunyi. Setelah ini pemain mendengar band yang sedang bermain, dan **mendengar hasil kabelnya**: sinyal bagus terdengar jernih, sinyal buruk terdengar sengau dan pecah.

## Yang didengar pemain
| Keadaan | Bunyinya |
|---|---|
| Di dalam studio, atau di tampilan Wire | Penuh dan jernih |
| Di luar studio | Pelan dan teredam dinding, hilang setelah 60 studs |
| Sinyal di bawah sasaran klien | Nada tinggi dan rendah hilang, lalu suaranya pecah |
| Beberapa studio bermain bersamaan | Hanya satu lagu: studio yang dimasuki, atau yang terdekat |
| Animasi buka kotak | Musik berhenti selama adegan |

Setiap jenis klien punya lagu sendiri (15). Setiap band istimewa boleh punya lagu sendiri; yang belum punya memakai lagu jenis kliennya. Lagunya instrumental.

## Cara kerja
- Server menulis nama lagu dan waktu mulainya pada orang pertama di band (`Song`, `SongAt`). Semua pemain di server mendengar bagian lagu yang sama.
- `shared/config/songs.luau`: nomor aset dan letak setiap lagu. Ditulis oleh alat. Tanpa nomor, game tetap diam seperti sekarang.
- `shared/config/music.luau`: keras, jarak, dan pengaruh sinyal. Ini yang disetel.
- `shared/sound/Songs.luau`: murni. Lagu mana, studio mana, sekeras apa, sejernih apa.
- `client/world/Music.luau`: memutarnya, dengan pergantian yang halus.

## Tombol bisu
Satu tombol kecil di sebelah kolom kiri, dengan tiga keadaan bergantian: semua suara, tanpa musik, tanpa suara. Pilihannya disimpan (simpanan versi 12, `sound`).

## Sumber musik
Stable Audio 3 Small Music, saudara dari model suara yang sudah dipakai (D70), dijalankan di laptop yang sama. Alatnya di `art/music/`. Yang harus dilakukan pemilik: menyetujui syarat model di Hugging Face, memilih lagu dengan mendengarkan, dan mengizinkan unggahan.

## Langkah
**Status 3 Jan 2027:** keempat langkah selesai (D77). Belum dicoba di HP dan dengan dua pemain.

1. Pemutar, aturan, tombol, simpanan, dan tesnya.
2. Alat pembuat lagu, halaman untuk memilih, dan penyusun berkasnya.
3. Uji di Studio dengan trek yang sudah ada sebagai pengganti.
4. Pemilik menyetujui syarat model; lagu dibuat, dipilih, diunggah; nomornya dipasang.

## Selesai jika
- Sesi terdengar di dalam studio, teredam dari luar, dan rusak kalau sinyalnya buruk.
- Dua studio yang bermain bersamaan tidak pernah terdengar bertabrakan.
- Pilihan tombol bisu masih sama setelah masuk lagi.

## Tidak termasuk
Musik latar kota dan suara vokal.
