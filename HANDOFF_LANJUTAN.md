# HANDOFF LANJUTAN — pindah ke sesi atau akun Claude lain

Ditulis 24 Des 2026. Berkas ini memberi sesi baru semua konteks yang tidak bisa dibaca dari kode. Status terakhir ada di §3.

## 1. Pesan pertama untuk sesi baru

Pemilik: buka Claude Code di folder `D:\Game_Roblox`, lalu tempel ini.

> Lanjutkan proyek game Roblox "Rent the Studio" di folder ini. Percakapan sebelumnya ada di akun lain dan tidak bisa kamu baca. Baca berurutan: `HANDOFF_LANJUTAN.md`, `CLAUDE.md`, `PLAN_M2.md`, lalu `DECISIONS.md` D35 sampai yang terakhir. Cek `git status`, `git log -5`, dan jalankan tesnya. Setelah itu beri tahu saya status proyek dan langkah berikutnya. Balas dalam bahasa Indonesia.

## 2. Pemilik dan cara kerja
- Pemula di Luau dan Roblox Studio, bekerja sendiri. Claude mengerjakan kode, pengujian di Studio, git, dan dokumen. Balas dalam bahasa Indonesia; kode dan identifier dalam bahasa Inggris. Jelaskan langkah Studio satu per satu.
- Pemilik menyerahkan keputusan teknis dan hal yang ambigu ke Claude. Putuskan, catat di `DECISIONS.md` dengan nomor berikutnya, lalu laporkan.
- **Push hanya kalau diminta.** Pola yang biasa: kerjakan, uji, commit, laporkan, tanya "Push?", baru push setelah dijawab ya. Jangan force-push.
- Unduhan, pengaturan keamanan, dan penghapusan permanen: minta izin dulu. Jangan meminta kredensial Roblox. **Enable Studio Access to API Services** diatur pemilik sendiri; sekarang mati, jadi setiap Play mulai dari nol dan tidak menyimpan.
- Jangan memakai nama band, logo, atau musik nyata. Jangan mengarang API Roblox: cek `https://create.roblox.com/docs/...md` (tambahkan `.md` di akhir alamat).
- Pemilik memakai dua monitor. YouTube di Chrome ada di monitor utama dan **tidak boleh hilang**; Studio ada di monitor kedua. Pakai mouse hanya saat menguji di Studio, lalu lepaskan kendali layar.
- Tombol Alt dan Windows di laptop ini ditukar lewat PowerToys. Alt sampai ke game sebagai `LeftMeta`.

## 3. Status

| Bagian | Keadaan |
|---|---|
| M0, M1 | Selesai, di `main` |
| M2 gelombang A–D | Selesai di `m2-alpha`: beberapa studio sekaligus (D39), staf (D40), quest (D41), Band Room dan band (D42), gaya studio (D43), studio 4–5 dan Pop Group (D44) |
| M2 gelombang E | Ringkasan telemetri dan lembar playtest selesai (D45), pembukaan dipendekkan (D46). **Penyetelan angka menunggu playtest** |
| Cabang aktif | `m2-alpha`. Belum digabung ke `main` |

Semua alat dan ruangan sejak Band Room masih berbentuk balok (`src/shared/ui/StoreProps.luau`). Model yang diimpor ke folder `Assets` di place dengan nama yang ada di `config/deviceVisuals.luau` menggantikannya sendiri; `scale` di berkas itu perlu disetel saat itu.

**Belum pernah diuji:** HP sungguhan, beberapa pemain sungguhan sekaligus dengan isi M2, dan orang selain pemilik. Playtest M1 dilewati atas keputusan pemilik (D42).

## 4. Pekerjaan berikutnya
**Dibagi dua sejak 25 Des 2026 (pemilik):** pengujian (poin 1–3) dikerjakan di akun lain, build M3 (poin 5) di sesi terpisah. Pencatatan sudah dicoba pemilik dan jalan. Sesi pengujian mulai dari persiapan di `PLAYTEST_M2.md` §1, lalu penguji pertama. Sebelum sesi, tutup panel Studio selain Rojo: area game yang pendek memunculkan tampilan layar kecil.

1. **Pemilik menjalankan playtest** dengan 3–5 orang memakai `PLAYTEST_M2.md`, minimal satu di HP sungguhan. Jawab pertanyaan pemilik tentang langkahnya satu per satu.
2. **Baca hasilnya** dengan `lune run tools/report` (log Studio di komputer ini) dan tabel wawancara, lalu bandingkan dengan §6 di `PLAYTEST_M2.md`.
3. **Setel angka:** isi `HANDS` di `tools/pace.luau` dengan waktu dari laporan, jalankan simulator, lalu ubah harga di `config/shop.luau` dan `config/studios.luau` atau bayaran di `config/archetypes.luau`. Catat sebagai keputusan baru.
4. **Yang bisa dikerjakan tanpa menunggu playtest:**
   - Perintah desain ART2D untuk alat gelombang C dan D. Id, colokan, dan ukurannya ada di `config/devices.luau` dan `config/deviceVisuals.luau`.
5. **M3** di cabang `m3-prestige`: rencana disetujui (D47), gelombang A (band istimewa, D48), B (koleksi dan pajangan, D49), dan C (pindah kota, D50) selesai. Kode gelombang D (monetisasi, D51) siap, sudah diuji di Studio, dan tersembunyi selama id di `config/robux` masih 0. Berikutnya: pemilik menerbitkan game dan membuat pass serta produk dengan `PANDUAN_ROBUX.md`. Perbaikan dari pengujian masuk ke `m2-alpha`, lalu digabung ke `m3-prestige`.
   - **Revisi 1 (D53, `REVISI_1.md`) selesai dikodekan di `m3-prestige`, belum dicoba di Studio.** Untuk revisi, pemilik meminta tanpa uji coba di Studio. Berikutnya: pemilik mencoba dengan menu admin (tombol mahkota), lalu memperbaiki yang ditemukan.
   - **Revisi 2 (D54, `REVISI_2.md`) selesai dikodekan dan sudah di-push di `m3-prestige`.** Plot bebas, studio meniru yang nyata, uang sampai triliunan, colokan realistis, aura, dan pemotret band. Ekonominya berubah total, jadi angka di `PLAYTEST_M2.md` tidak berlaku untuk cabang ini.
   - **Revisi 3 (D55, D56, `REVISI_3.md`) selesai dikodekan dan sudah di-push di `m3-prestige`.** Plafon tinggi, klien terbaik ke studio terbaik, bayaran di atas NPC, toko Robux bergambar, dan kotak Encore dengan panggungnya. 
   - **Revisi 4 (D57, `REVISI_4.md`) selesai dikodekan dan sudah di-push di `m3-prestige`.** Encore Hall di tengah peta, tombol Teleport, studio lebih luas, pengali Cash per alat, 50 alat Cash dengan Instrument Hall, plat manfaat, dan ikon baru. Untuk mencoba kotak tanpa Robux: sebagai admin, Teleport ke **Encore cases**, lalu tekan E di podium.
   - **Revisi 8 (D67, `REVISI_8.md`) selesai dikodekan di `m3-gedung-studio` (sama dengan `case-openings`) dan sudah di-push, belum dicoba di Studio.** Animasi buka kotak main langsung sebagai 3D di game, dengan gerak, kamera, dan lampu dari Blender. Menggantikan pemutar video Revisi 7 (D65). Trek suaranya sudah diunggah gratis (nomor aset 115458819245802); pemasangannya di commit terakhir `case-openings` belum di-push. Mencobanya: Play, pilih plot, tombol **Admin**, **Passes and products**, lalu **Get** di sebuah kotak. Yang paling perlu dilihat: terang gelapnya (`config/caseScenes`: `lamp` dan `ambient`) dan kelancarannya di HP.
   - **Suara seluruh game (D70, `PLAN_SUARA.md`) selesai di cabang `game-sounds` dan `revisi-9`, sudah dicoba di Studio, belum di HP.** Cabang ini berisi `m5-trading`, `revisi-9` af291e1, dan trek buka kotak versi 2. Menyetel kerasnya: `config/sounds`. Membuat atau mengganti suara: `art/sound/README.md`.
   - **Gaya peta (D58) selesai dikodekan dan sudah di-push di `m3-prestige`.** Sumbernya halaman "Gaya Peta" di Figma. Angkanya ada di `MAP.md` §9.
   - **Revisi 5 (D59, `REVISI_5.md`) selesai dikodekan di `m3-prestige`, belum dicoba di Studio.** Sudah di-push sebagai bagian dari `m3-gedung-studio`; cabang `m3-prestige` di GitHub belum memuatnya. Kartu klien hilang dari HUD, kolom tombol kiri, kasir, cahaya studio, bonus reputasi dari case, dan pendapatan per detik di tiap studio.
   - **Gedung studio baru (D60) ada di cabang `m3-gedung-studio`**, dari `m3-prestige` setelah Revisi 5. Pemilik sudah melihatnya sekali di Studio. Sudah di-push. Kalau pemilik setuju, gabungkan ke `m3-prestige`. Lampu studio yang menyilaukan dari luar diperbaiki di cabang yang sama (D61), dan terang di dalamnya diturunkan (D62); penyebabnya ada di Revisi 5, jadi `m3-prestige` masih silau sampai digabung.
   - **Revisi 6 (D63, `REVISI_6.md`) selesai dikodekan di `m3-gedung-studio` dan sudah di-push, belum dicoba di Studio.** Inventory per bagian dengan Place all, beli beberapa sekaligus, dan tombol atap.
   - **Karpet studio (D66) selesai dikodekan di `m3-gedung-studio` dan sudah di-push, belum dicoba di Studio.** Sumbernya halaman "Gedung Studio" di Figma, bagian 6.
   - **Trading antar pemain (D68, `PLAN_M5_TRADING.md`) selesai dikodekan di `m5-trading`** (dari `m3-gedung-studio`), belum dicoba di Studio dan belum di-push. Trading Post di taman tengah, daftar pemain, meja dengan dua langkah persetujuan, dan transfer yang tidak bisa menggandakan alat. Mencobanya perlu dua pemain: di Studio pilih mode uji **Server & Clients** dengan 2 klien. Langkahnya di akhir `PLAN_M5_TRADING.md`.
   - **Audit pemain dan Revisi 9 (D69, `AUDIT_PEMAIN.md`, `REVISI_9.md`) selesai di `revisi-9`** (dari `m5-trading`), sudah dicoba di Studio, belum di-push. Yang belum: musik dan suara (sesi lain mengerjakannya, dan unggahannya butuh izin pemilik), isi baru per kota, klien langganan, papan peringkat, dan lencana.
   - **Revisi 10 (D71, `REVISI_10.md`) selesai di `revisi-10`** (dari `game-sounds`, jadi berisi semuanya sampai sekarang), dicoba di Studio dengan berkas terpisah, belum di-push dan belum digabung ke `revisi-9`. Klien langganan, klien dan alat khas tiap kota, pencapaian, papan peringkat, dan jeda ruang yang lebih pendek. Sisa audit: musik saat band bermain dan tombol bisu.
   - **Dua belas hiasan baru (D72) selesai di cabang `hiasan`** (dari `revisi-9`), sudah dicoba di Studio, belum di-push. Ini tahap A dari `PLAN_KUNJUNGAN.md`; berikutnya tahap B, kunjungan dan Applause.
   - **Gedung Music Store baru (D73) selesai di cabang `music-store`** (dari `hiasan`), sudah dicoba di Studio, belum di-push. Gambar `halo.png` belum diunggah: tanyakan pemilik dulu. Jumlah part kota tinggal 3 dari batas.
   - **Enam band Epic terakhir dengan gaya baru (D75) selesai di cabang `band-epic`** (dari `music-store`), sudah dicoba di Studio, belum di HP. Dari Part biasa, tanpa unggahan; panduannya `art/bands/README.md`. Cabang `bahasa-indonesia` juga berasal dari `music-store` dan belum dites; saat digabung, yang bentrok hanya berkas catatan.
   - **Tujuh belas band lama dibuat ulang (D76) di cabang `band-redesign`** (dari `band-epic`), sudah dicoba di Studio, belum di HP. Semua band istimewa sekarang dari Part, dan tangga grade-nya ada di D76 dan `art/bands/README.md`. Cabang ini juga memperbaiki nama yang hilang di atas kepala dan aura pedestal. Berikutnya kalau pemilik mau: 17 band Rare di daftar.
   - **Musik sesi dan tombol suara (D77, `PLAN_MUSIK.md`) selesai dikodekan di cabang `session-music`** (dari `band-redesign`), sudah dicoba di Studio dengan trek pengganti. Lagunya sudah dibuat dan dipilih pemilik (38 lagu, `art/music/picks.json`), tetapi belum ada di game: tiga berkas di `D:/stable-audio/songs/out` menunggu izin unggah ke Roblox. `songs.luau` yang cocok ada di folder yang sama; salin ke `src/shared/config`, lalu isi nomornya dengan `pack.py id`. Selama nomornya 0, tes menolaknya. Langkahnya di `art/music/README.md`. Saat `bahasa-indonesia` digabung ke sini: tombol bahasa dan tombol suara memakai tempat yang sama di `HudController.build`, dan git tidak akan melaporkannya sebagai bentrok. Taruh tombol bahasa di bawah tombol suara.
   - **Sejak 27 Des 2026 pemilik kembali meminta uji di Studio.** Caranya tanpa mengambil layar: `tools/studio/play.py`, lihat §5.
6. Gabungkan `m2-alpha` ke `main` setelah playtest dan persetujuan pemilik.

**Sesi desain ART2D** (di akun lama) mengerjakan cabang `art-2d-concepts`. Gambar drum kit dan bass menunggu persetujuan pemilik; keyboard, mixer 8ch, power strip 6, dan ruangan Band Room belum digambar. Perintahnya: `HANDOFF_ART2D_M2.md`. Alat gelombang C dan D belum punya perintah desain.

## 5. Perintah
Di Git Bash, jalankan dulu `export PATH="$HOME/.rokit/bin:$PATH"`.

| Untuk | Perintah |
|---|---|
| Sinkron ke Studio | `rojo serve` (port 34872), lalu **Connect** di panel Rojo |
| Tes | `lune run tests/run` atau `lune run tests/run Bands` untuk satu berkas |
| Main di Studio dari sini | `python tools/studio/play.py tools/studio/opening.txt <folder gambar>`: klik, tarikan, dan tombol sungguhan lewat server MCP bawaan Studio, di latar belakang. Studio harus terbuka dengan place-nya, Rojo tersambung, dan MCP Studio menyala. Daftar perintahnya di awal berkas itu |
| Format dan lint | `stylua src tests tools` dan `selene src tests tools` |
| Cek build | `rojo build -o /tmp/x.rbxl` |
| Gambar tanpa Studio | peta: `lune run tools/look town.json` lalu Blender dengan `tools/look.py`; layar: `lune run tools/screen <folder>`; ikon: `lune run tools/icons icons.html` |
| Model kotak Encore, alat Cash, dan stiker ikon | ubah skrip di `art/blender/encore`, `instruments`, atau `icons`, lalu Blender 4.2 dengan `to_parts.py` di folder itu (perintahnya di awal berkas); gambar: `lune run tools/cases <folder>` dan `lune run tools/instruments <folder> guitar` |
| Animasi buka kotak Encore | adegan 3D di game (D67): ubah skrip di `art/blender/encore/openings`, lalu `bash play_all.sh` dan `python to_luau.py` di folder itu (perintahnya di `README.md`); gambar: `lune run tools/openings <folder> forgefire` lalu Blender dengan `tools/openings.py`. Filmnya (D64) tidak ikut git: hanya ada di `art/openings/` pada worktree `.claude/worktrees/case-openings` |
| Band istimewa | ubah `art/bands/<band>.py`, lalu `python art/bands/build.py`; gambar: `lune run tools/bands <folder> play` lalu Blender dengan `art/bands/look_bands.py` |
| Lagu klien | `art/music/README.md` |
| Simbol satu warna | ubah `art/blender/icons/glyphs.json`, lalu `python art/blender/icons/glyphs_to_luau.py src/shared/ui/IconGlyphs.luau` |
| Hasil playtest | `lune run tools/report`, atau `lune run tools/report 3` untuk 3 hari terakhir |
| Simulator ekonomi | `lune run tools/pace 90 staff podcast/electronic/rock` (penjelasan di awal berkasnya); beberapa kota: `lune run tools/pace 400 staff cities` |

Sebelum commit: tes lulus, `stylua --check`, `selene`, dan `rojo build` bersih, serta tidak ada berkas sementara.

## 6. Peta kode

| Tempat | Isi |
|---|---|
| `src/shared/config/` | Semua angka dan daftar: alat, klien, harga, studio, gaya, staf, quest, tata letak plot dan toko |
| `src/shared/signal/` | Aturan kabel, skor, petunjuk (`Hints`), penyambung otomatis (`AutoPatch`) |
| `src/shared/clients/` | Antrean, sesi, tempat berdiri, pilihan studio (`Assign`), kecocokan alat (`Fit`), pendapatan per detik (`Income`), gaya (`Style`), band istimewa (`Bands`) dan jadwalnya (`Encore`) |
| `src/shared/studio/` | Jenis dan id studio (`Studios`), penempatan alat (`Layout`), penempatan otomatis (`Arrange`), isi inventory per bagian (`Stock`), jalan di lantai (`FloorRoute`), akustik |
| `src/shared/plot/` | Tempat studio di plot (`Site`), dan urutan perakitan bangunan baru (`Assembly`) |
| `src/shared/economy/` | Penulisan uang (`Money`), harga dan bayaran (`Economy`), pertumbuhannya (`Scale`) |
| `src/shared/game/Actions.luau` | Satu-satunya tempat yang mengubah data pemain |
| `src/shared/tutorial/` | Langkah tutorial (`Tutorial`), dan kalimat serta sasaran sorotannya (`Guide`, D52); digambar oleh `client/controllers/GuideController` dan `client/ui/GuideView` |
| `src/shared/collection/` | Alat khas band yang dimiliki (`Collection`) dan transaksinya (`Deal`); nomor seri di `src/server/lib/SerialBook` |
| `src/shared/city/` | Kota, syarat pindah, Brand Equity, dan bonus (`City`); kalimatnya (`CityText`); angkanya di `config/cities` |
| `src/shared/robux/` | Pass, produk, dan booster (`Robux`), dan pembayaran struk tepat satu kali (`Receipts`); daftarnya di `config/robux`, layanannya `PassService` dan `PurchaseService` |
| `src/shared/cases/` | Kotak Encore: peluang, kepemilikan, dan panggung (`Cases`), model dari Part (`Art`, `art/`), adegan buka kotak dari Blender (`scenes/`) dan pembacanya (`Reel`); daftarnya di `config/cases`, layanannya `CaseService`, panggungnya `server/lib/EncoreStage`, auranya `client/world/CaseAura`. Pemutar adegannya `client/world/CaseScene`, dengan `CaseSet`, `CaseEvents`, dan `CaseSound` |
| `src/shared/config/instruments.luau` | 50 alat Cash (D57). `config/devices`, `shop`, `deviceVisuals`, dan `store` mengambil bagiannya dari sini; modelnya `ui/Instruments`, pengali bayarannya `clients/Rent` |
| `src/shared/config/town.luau` | Palet dan jarak gaya peta (D58). Bendanya di `server/lib/Props`, `Trees`, dan `Turf`; `Scenery` dan `Park` memasangnya; tepi plot terpilih di `client/world/PlotEdge` |
| `src/shared/sound/` | Bunyi apa untuk kejadian apa (`Cues`), dan musik sesi (`Songs`); diputar oleh `client/world/Sfx` dan `Music`, lewat saluran di `world/Mixer` |
| `src/shared/ui/` | Ikon (`IconArt`, `IconGlyphs`, `Stickers`), model kecil dari Part (`StoreProps`, `Instruments`) |
| `src/shared/save/Schema.luau` | Simpanan versi 12 dan pemindahan dari versi lama |
| `src/server/services/` | Remote dan keadaan server; setiap remote divalidasi dengan `Guard` dan `RateLimit` |
| `src/server/lib/` | Pembangun plot (`PlotBuilder`: `Yard`, `Shells` untuk ruangan, `Houses` untuk bentuk luarnya, `Carpets` untuk lantainya, `Gear`, `Sockets`) dan toko, NPC (`ClientFigures`, `ClientGroup`, `FanCrowd`), model (`AssetLibrary`) |
| `src/client/controllers/`, `ui/`, `world/` | Tampilan saja; server yang memutuskan |

Modul di `src/shared` adalah logika murni tanpa Instance, kecuali `ui/StoreProps`, `ui/Instruments`, `ui/Stickers`, `ui/BandArt`, dan `cases/Art`.

## 7. Menguji di Studio
- Place: **Rent The Studio** (di cloud, belum dipublikasikan). Folder `Assets` ada di place, bukan di git.
- Pola yang dipakai: buat dua berkas sementara yang ikut tersinkron lewat Rojo, lalu hapus sebelum commit.
  - `src/server/services/TempGrant.luau`: memakai `PlotService.onClaimed` untuk memberi Cash, reputasi, studio, dan alat lewat `Actions`.
  - `src/client/controllers/TempAuto.luau`: mengambil plot dengan `RequestClaimPlot:FireServer(1)` dan mencetak hasil dengan awalan `TEMPAUTO`.
- Hasil cetak juga ada di log terbaru di `%LOCALAPPDATA%\Roblox\logs`. Abaikan peringatan Assistant dan `rbxassetid://203785492`.
- Uji tampilan HP: **Test → Device Simulator**, iPhone 7 mendatar.
- Kalau panel Rojo menampilkan `WebSocket error`: jalankan lagi `rojo serve`, klik **Okay**, lalu **Connect**.
- Jangan mencentang dialog "I trust this code" di Studio atas nama pemilik.

## 8. Hal yang pernah menjebak
- Tombol di Studio 0.750 kadang tergambar tetapi tidak bisa diketuk. `client/ui/Taps.luau` memperbaikinya; jangan dihapus.
- Baris Luau yang dimulai dengan `(` sesudah pemanggilan fungsi dianggap lanjutan pemanggilan itu.
- `ProximityPrompt.UIOffset` positif bergerak ke atas.
- Kota tidak memakai Terrain. Tanah hanya ada di tempat yang disebut `Scenery.buildGround`; lahan baru butuh `Turf.lay` sendiri, dan `tests/Map` mencari lubangnya.
- Dua permukaan datar berbeda warna di ketinggian yang sama berkedip di game. Beri selisih minimal 0,015 stud.
- `rojo serve` 7.7.1 bisa crash (`change_processor.rs`) saat banyak berkas ditulis ulang cepat. Jalankan lagi, lalu **Connect**.
- Jumlah channel saja tidak cukup untuk mengecek mixer. Hitung per jenis colokan (XLR, TS, TRS) untuk setiap band.
- Log Studio memotong baris di 1.023 karakter. Data yang dicetak untuk dibaca alat harus dipecah (`SessionReport.lines`).
- Roblox tidak menggambar `BillboardGui` yang menempel pada part yang tertutup part lain. Tempelkan pada part tak terlihat (`Transparency = 1`) di tempat terbuka, seperti `_Tag` di atas topi band istimewa.
- Studio yang diminimalkan tidak menggambar apa pun: gambar dari `tools/studio/play.py` jadi gelap polos. Jendelanya boleh tertutup jendela lain, asal tidak diminimalkan.
- Skrip berisi backslash jangan dikirim lewat heredoc Bash di laptop ini; tulis dulu ke berkas.
- Jangan `cd` ke `.claude/worktrees/...`; pakai `git show <cabang>:<berkas>`.
