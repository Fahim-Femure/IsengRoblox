# PLAN — Milestone 2: Alpha

Status: **K1–K10 disetujui pemilik 2026-12-24 (D38).** Gelombang A selesai (D39). Staf dari gelombang D (D40) dan quest dari gelombang E (D41) sudah dikerjakan lebih dulu. Gelombang B (D42), C (D43), dan D (D44) selesai; pemilik melewati playtest M1 (K1). Gelombang E: ringkasan telemetri dan lembar playtest selesai (D45); penyetelan angka menunggu playtest.

Cabang: `m2-alpha`, dibuat dari `main` setelah `m1-vertical-slice` digabung.

Rujukan:
- ROADMAP M2
- GDD 3 (sinyal), 4 (klien), 5 (studio dan spesialisasi), 7 (ekonomi), 9 (quest)
- MAP §7 dan D25 (ukuran S3–S5)
- ART §7.3 (aset M2)
- D28 (40 NPC biasa; 25 di antaranya untuk klien M2)
- D36 dan D37 (penempatan bebas, klien berjalan, Music Store)

**Tujuan M2:** isi game sampai Pro Studio, dan pilihan pemain mulai terasa berbeda.
Beberapa studio jalan bersamaan → band datang → tiap studio punya spesialisasi → staf mengerjakan tugas yang berulang → sampai studio ke-5.

---

## 1. Keputusan

| # | Usulan | Alasan |
|---|---|---|
| K1 | **Playtest M1 dilakukan sebelum gelombang B.** Gelombang A boleh mulai sekarang. | ROADMAP menyebut gerbang M0 dan M1: apakah menyambung kabel menyenangkan untuk orang lain. Itu belum pernah diuji selain oleh pemilik. Gelombang B menambah sampai 14 kabel per band. Kalau penyambungan terasa membosankan, isinya harus dirancang ulang sebelum dibuat, bukan sesudah. |
| K2 | **Satu klien aktif per studio, semua studio boleh jalan bersamaan.** Sekarang pemain hanya bisa melayani satu klien dalam satu waktu, berapa pun studionya. | Tanpa ini studio kedua hampir tidak menambah pendapatan, dan studio 3–5 tidak ada gunanya. |
| K3 | **Satu band datang sebagai rombongan 2–4 orang** dan memakai satu tempat antre. Tiap anggota berdiri di dekat alatnya. | Trio yang tampil sebagai satu orang terasa salah. Modelnya sudah ada (D28). Lebih dari 4 orang × 6 pemain berisiko berat di HP. |
| K4 | **Alat baru dibuat balok polos dulu,** modelnya menyusul dari ART2D dan Blender per gelombang. | Kode dan angka bisa diuji tanpa menunggu gambar. Model tinggal dipasang lewat config, seperti di M1 (D31). |
| K5 | **Daftar alat dipangkas.** Tidak dibuat di M2: DI box, pedal, preamp, headphone. Controller memakai kabel `TRS` biasa, tanpa USB dan MIDI. Monitor studio berupa speaker aktif seperti speaker kecil. (Mengubah D11 poin 5 dan ART §7.3.) | Tidak satu pun klien membutuhkan alat itu. USB, MIDI, dan monitor pasif masing-masing butuh jenis colokan atau alat penguat baru untuk hasil main yang sama. |
| K6 | **Spesialisasi dipilih per studio, terbuka saat Band Room dibeli.** Pilihan pertama gratis. Menggantinya berbayar 20% harga studio itu (minimal 500 Cash). | GDD 5.3 meminta biaya ganti supaya pilihan terasa penting. Gratis di awal supaya pemain berani mencoba. |
| K7 | **Staf dibayar sekali dengan Cash, direkrut di lobi.** **Teknisi** menyambung kabel sebuah studio secara otomatis. **Resepsionis** menerima klien dan memulai sesi sendiri di studio yang sudah siap. | Dengan 3–5 studio, menerima dan memulai satu per satu menjadi pekerjaan klik. Lobi sudah ada tetapi belum punya fungsi. |
| K8 | **Harga dan target waktu awal:** Band Room 6.000, Recording Studio 25.000, Pro Studio 90.000. Target main aktif: ±30 menit, ±1,5 jam, ±3 jam, dan ±5 jam untuk studio 2, 3, 4, dan 5. | GDD hanya punya harga studio 2 dan 3. Angka ini hitungan kasar dengan asumsi bayaran dan jeda klien, bukan hasil uji. Simulator di gelombang A dan data playtest akan menggantinya. |
| K9 | **Quest:** 3 harian dan 1 mingguan, berganti pukul 00.00 UTC, dari daftar tetap di config. Hadiah Cash dan reputasi. Tidak ada hukuman kalau terlewat. | Cukup untuk "sederhana" di ROADMAP. |
| K10 | **Simpanan versi 4:** spesialisasi per studio, staf, dan quest. Simpanan versi 3 tetap utuh. | Aturan proyek: skema punya `version` dan pindahannya dites. |

## 2. Lingkup

**Masuk**
- Studio 3–5 di lahan yang sudah dicadangkan (D25), termasuk ruang kontrol di studio 4 dan 5.
- 6 jenis klien baru: Punk Trio, Cover Band, Metal Four-piece, Synth Duo, Jazz Quartet, Pop Group.
- 14 alat baru (§3), 4 spesialisasi (§4), 2 staf, quest.
- Perawatan akustik di studio 4 yang menaikkan skor sinyal (`roomFactor`, GDD 3.4).
- Simulator ekonomi dan ringkasan telemetri untuk menyetel angka.

**Sudah ada, tidak dibuat lagi**
- Mode bantuan penyambungan: tombol **Suggest**.
- Rangka toko: barang "Coming soon" di Music Store tinggal dibuka.

**Tidak masuk**
- Prestige, monetisasi Robux, band istimewa, trading (M3 ke atas).
- Pendapatan saat offline, gangguan sinyal (dengung, feedback), suara klien.
- Lokalisasi dan dukungan gamepad (M4).

## 3. Alat baru

Channel = jumlah input mixer yang dipakai.

| Alat | Colokan | Channel | Dipakai | Gelombang |
|---|---|---|---|---|
| Drum kit | 3 keluaran XLR (mic) | 3 | Punk, Cover, Metal, Jazz | B |
| Bass | 1 keluaran TS (instrumen) | 1 | Punk, Cover, Metal, Jazz | B |
| Keyboard | 1 keluaran TRS (line) + daya | 1 | Cover, Pop | B |
| Mixer 8ch | 5 XLR, 1 Hi-Z, 2 line, 1 keluaran + daya (D42) | — | semua band | B |
| Power strip 6 | 6 soket | — | studio 3 ke atas | B |
| Mic kondenser | 1 keluaran XLR | 1 | Jazz; pengganti lebih baik untuk mic dinamis | C |
| Mic broadcast | 1 keluaran XLR | 1 | Podcast; pengganti lebih baik untuk mic dinamis | C |
| Synth | 1 keluaran TRS (line) + daya | 1 | Synth Duo | C |
| Controller | 1 keluaran TRS (line) + daya | 1 | Synth Duo | C |
| Piano | 2 keluaran TRS (line) (D43) | 2 | Jazz | C |
| Mixer 16ch, monitor studio, pemutar backing track | line dan XLR + daya | — / — / 1 | Pop, studio 4–5 | D |
| Patch panel | kotak colokan dekat band: 8 kabel masuk, 1 keluar ke mixer (D44) | — | studio 5 | D |

- **Aturan pengganti:** klien yang meminta mic dinamis juga menerima mic kondenser atau broadcast. Ini aturan baru di logika klien.
- **Cek hitungan band terbesar di gelombang B.** Punk Trio: drum 3 + 2 gitar lewat amp 2 + bass 1 + vokal 1 = 7 channel. Colokannya pas di mixer 8ch: 4 XLR, 1 Hi-Z, 2 line. Dayanya 4 soket: 2 amp, mixer, speaker. Cover Band memakai kedelapan channel: 5 XLR, 1 Hi-Z, 2 line (D42).
- Audio interface (GDD 5.2) digabung ke mixer 16ch, karena perannya di game sama: tujuan akhir sinyal.

## 4. Spesialisasi (angka awal)

| Spesialisasi | Klien yang cocok | Bonus bayaran | Efek kedua |
|---|---|---|---|
| Rock | Garage, Punk, Cover, Metal | × 1,3 | target sinyal klien turun 8 poin (lebih tahan noise) |
| Acoustic | Solo, Jazz | × 1,4 (D43) | kenyamanan ruangan dihitung + 2 |
| Electronic | Synth, Pop | × 1,4 (D43) | + 2% bayaran per poin sinyal di atas target, maksimal 20% (D43) |
| Podcast | Podcast | × 1,5 (D43) | sesi 30% lebih singkat |

Klien yang tidak cocok tetap boleh dilayani dengan bayaran normal. Tidak ada penalti.

## 5. Gelombang kerja

Setiap gelombang berakhir dengan tes, uji di Studio (desktop dan simulator HP), dan laporan.

### Gelombang A — Beberapa studio sekaligus (tanpa aset baru)
- `clients/Session` dan `ClientService`: satu sesi aktif per studio. Terima klien ke studio tertentu.
- Kedatangan klien menyesuaikan jumlah studio.
- HUD: daftar studio kecil dengan statusnya (kosong, menunggu, main, sisa detik). Ketuk untuk pindah ke studio itu.
- Simulator ekonomi: `lune run tools/pace` menghitung waktu sampai tiap studio dari config asli, menggantikan hitungan kasar di K8.
- **Hasil untuk pemilik:** dua studio M1 menghasilkan bersamaan.
- **Selesai 24 Des 2026 (D39).** Dua studio bersamaan menghasilkan 55% lebih banyak Cash per menit di simulator. Practice Room terbuka di menit ke-16 untuk pemain yang cekatan (target K8: ±30 menit untuk pemain biasa).

### Gelombang B — Band Room dan band pertama
- ~~Mulai setelah playtest M1 (K1).~~ Dilewati atas keputusan pemilik.
- Tambahkan Band Room dan alatnya ke `ROUTE` di `tools/pace`, lalu setel harga dan syarat reputasi sebelum diuji di Studio.
- Studio 3 di lahan kiri, 5 alat baru, 3 klien baru (Punk Trio, Cover Band, Metal Four-piece).
- Rombongan 2–4 NPC berjalan bersama dan berdiri di alat masing-masing.
- Kamera close-up dan jalur kabel diuji dengan 14 kabel di layar HP. Ini risiko terbesar di gelombang ini.
- Section "Coming soon" di toko menjadi "Drums & Keys".
- **Selesai 24 Des 2026 (D42),** dengan alat dan ruangan dari balok. Model menyusul dari ART2D dan Blender.

### Gelombang C — Spesialisasi
- Pilih dan ganti spesialisasi per studio, simpanan versi 4.
- 5 alat, Synth Duo dan Jazz Quartet, aturan alat pengganti.
- Antrean lebih sering mengirim klien yang cocok dengan spesialisasi studio pemain.
- **Selesai 24 Des 2026 (D43),** dengan alat dari balok.

### Gelombang D — Studio 4 dan 5, staf
- Recording Studio dan Pro Studio dengan ruang kontrol, perawatan akustik, alat sisanya, Pop Group.
- ~~Teknisi dan Resepsionis di lobi.~~ Selesai lebih awal (D40). Di gelombang ini tinggal tingkatan staf untuk 3–5 studio.
- Uji kelancaran: 6 plot penuh di satu server.
- **Selesai 24 Des 2026 (D44),** dengan alat dan ruangan dari balok.

### Gelombang E — Quest dan penyetelan
- ~~Quest harian dan mingguan.~~ Selesai lebih awal (D41).
- ~~Ringkasan telemetri: waktu ke tiap studio, klien yang paling sering ditolak, titik berhenti.~~ Selesai (D45): `lune run tools/report`.
- Pembukaan dipendekkan dengan tombol `Set up` (D46).
- Setel harga dan bayaran dari data, lalu playtest internal.

## 6. Aset (sesi ART2D dan Blender, berjalan paralel)

| Untuk gelombang | Lembar konsep |
|---|---|
| B | drum kit, bass, keyboard, mixer 8ch, power strip 6, modul Band Room (T3) |
| C | mic kondenser, mic broadcast, synth, controller, piano |
| D | mixer 16ch, monitor, pemutar backing track, patch panel, panel akustik lanjutan, modul studio 4 dan 5, meja konsol, kaca pemisah |

Permintaan desain untuk gelombang B: `HANDOFF_ART2D_M2.md`. Gelombang C dan D menyusul.

## 7. Kriteria selesai (ROADMAP)

- Pemain bisa mencapai studio 5. Waktunya diukur dan dibandingkan dengan target K8.
- Setiap spesialisasi terasa berbeda: di simulator, selisih pendapatan antara keempatnya di bawah 15%, dan di playtest tidak ada yang selalu dipilih.
- Retensi hari pertama dari playtest internal dicatat sebagai angka dasar.
- Semua remote baru tervalidasi, dan input aneh dites seperti di M1.
- Simpanan versi 3 pindah ke versi 4 tanpa kehilangan apa pun.
- Tes, lint, format, dan `rojo build` bersih.

## 8. Yang Anda (pemilik) lakukan

1. ~~Setujui atau ubah K1–K10.~~ Selesai.
2. Jalankan playtest dengan 3–5 orang memakai `PLAYTEST_M2.md`, minimal satu di HP sungguhan. Bisa berjalan selama gelombang A dikerjakan.
3. Meneruskan perintah desain ke sesi ART2D.

## 9. Risiko

| Risiko | Penanganan |
|---|---|
| Menyambung 14 kabel terasa seperti pekerjaan | Playtest dulu (K1). Cadangan: colokan drum jadi satu, atau Teknisi tersedia lebih awal. |
| Layar HP terlalu penuh dengan 5 studio | Daftar studio ringkas di HUD, hanya studio yang sedang dilihat yang lengkap. Uji iPhone 7 di setiap gelombang. |
| Banyak NPC dan alat membuat HP berat | Rombongan maksimal 4, NPC jauh tidak digambar. Diukur di gelombang B dan D. |
| Lingkup M2 besar | Lima gelombang dengan laporan. Yang tidak ada di §2 ditolak. |
| Angka ekonomi meleset | Simulator memakai config yang sama dengan game, dan angkanya disetel di gelombang E. |
