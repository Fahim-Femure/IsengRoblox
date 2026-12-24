# PLAYTEST M2 — Lembar uji alpha

Menggantikan `PLAYTEST_M1.md` dan `PLAYTEST_M0.md`, yang belum pernah dijalankan ke orang lain. Lembar ini menjawab tiga hal:
1. Apakah pemain baru paham game ini tanpa dibantu? (M1)
2. Apakah menyambung kabel menyenangkan? (M0, K1)
3. Berapa lama tiap langkah bagi pemain biasa, supaya harga dan bayaran bisa disetel? (M2, gelombang E)

Uji ke **3–5 orang** yang belum pernah melihat game ini, satu per satu, sekitar 35 menit per orang. Minimal satu di HP sungguhan (§5).

---

## 1. Persiapan (sekali)
1. Buka terminal di folder proyek dan jalankan `rojo serve`.
2. Buka place **Rent The Studio** di Roblox Studio. Di panel Rojo klik **Connect**. Kalau muncul `WebSocket error`: jalankan lagi `rojo serve`, klik **Okay**, lalu **Connect**.
3. Buka **File → Experience Settings → Security**. Pastikan **Enable Studio Access to API Services** mati, supaya setiap penguji mulai dari nol.
4. Tutup jendela lain. Penguji hanya melihat Studio.

## 2. Saat sesi berjalan
Tekan **Play**, lalu ucapkan persis ini:
> "Ini game mengelola studio musik. Main saja seperti biasa selama 30 menit. Bicaralah keras-keras apa yang kamu pikirkan. Saya tidak boleh membantu."

- Jangan menunjuk atau menjelaskan. Kalau ditanya, jawab: "Menurutmu bagaimana?"
- Kalau penguji buntu **3 menit**, catat apa yang sedang ia coba, lalu boleh berkata: "Coba baca kotak di atas."
- Di menit ke-30 tanyakan **"Menurutmu tujuan game ini apa?"** dan catat jawabannya persis.
- Tekan **Stop** setelah selesai, jangan sebelumnya. Progres penguji hilang saat Stop, tetapi datanya sudah tercatat.

**Yang perlu kamu perhatikan sendiri** (tidak tercatat otomatis):
- Apakah ia menemukan tombol **Wire**, dan apakah ia menarik kabel atau mengetuk colokan?
- Apakah ia menaruh alat sendiri atau menekan **Set up**? Kalau menaruh sendiri lama, apa yang membuatnya lama?
- Apakah ia menata ulang studionya tanpa disuruh?
- Apakah ia tersenyum, mengeluh, atau diam lama? Di bagian mana?
- Kalau sampai Band Room: apakah 14 kabel terasa seru atau melelahkan?

## 3. Wawancara (skala 1–5, 1 = sangat tidak setuju)
1. Saya paham apa yang harus saya lakukan.
2. Saya tahu kenapa bayaran klien bisa besar atau kecil.
3. Menyambung kabel terasa memuaskan.
4. Menyambung kabel terasa seperti pekerjaan yang membosankan.
5. Mencolok kabel daya terasa merepotkan.
6. Menunggu sesi 20 detik terasa terlalu lama.
7. Saya ingin membuka studio berikutnya.
8. Saya mau main lagi besok.

Pertanyaan terbuka: bagian paling membingungkan? Paling seru? Satu hal yang ingin diubah?

## 4. Hasil
Waktu, klien, kabel, uang, dan titik berhenti dicatat otomatis. Setelah semua sesi, jalankan di folder proyek:

```powershell
lune run tools/report
```

Perintah itu membaca catatan Studio di komputer ini untuk 24 jam terakhir dan menampilkan semua sesi berdampingan. Untuk 3 hari terakhir: `lune run tools/report 3`. Sesi di bawah 1 menit dilewati.

Isi tabel ini untuk yang tidak tercatat otomatis:

| # | Perangkat | Buntu saat | Tujuan game menurut penguji | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Q8 | Catatan |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | | | | | |
| 2 | | | | | | | | | | | | |
| 3 | | | | | | | | | | | | |
| 4 | | | | | | | | | | | | |
| 5 | | | | | | | | | | | | |

Kirim hasil `tools/report` dan tabel ini (atau fotonya) ke Claude.

## 5. HP sungguhan
Ini butuh game yang dipublikasikan. Publikasikan sebagai **Private**, batasi **6 pemain** per server, lalu beri izin main ke penguji. Data dari HP **tidak** masuk ke `tools/report`. Ringkasannya muncul di Creator Hub, bagian Analytics. Jadi catat sendiri: menit beli pertama, kabel pertama, dan Band Room.

Perhatikan khusus: apakah colokan mudah diketuk, apakah ia mencubit untuk memperbesar, dan apakah game terasa lancar.

## 6. Cara membaca hasil

| Hasil | Keputusan |
|---|---|
| ≥ 80% menyelesaikan tutorial tanpa bantuan dan bisa menyebut tujuan game | Kriteria M1 lulus. |
| ≥ 80% memasang kabel pertama < 2 menit setelah klien diterima, rata-rata Q3 ≥ 4 dan Q4 ≤ 2 | Gerbang M0 lulus. |
| Q4 tinggi atau Q3 rendah | Sederhanakan kabel: satu colokan untuk drum, atau Teknisi lebih murah dan lebih awal. |
| Rata-rata Q5 ≥ 4 | Ubah `economy.autoPower` menjadi `true`. |
| Beli pertama di luar 30–60 detik setelah memilih plot | Setel ulang teks tutorial atau harga awal. |
| Menaruh alat pertama lebih dari 60 detik ("placing the first gear") | Lihat catatanmu: tombol **Set up** tidak terlihat, atau menaruhnya sulit. |
| Practice Room jauh dari 30 menit, atau Band Room jauh dari 1,5 jam | Isi `HANDS` di `tools/pace.luau` dengan angka dari laporan (detik per kabel, waktu ke toko, tunggu klien), lalu setel harga. |
| Satu jenis klien paling sering ditolak atau pulang | Cek alat dan bayaran klien itu. |
| Beberapa orang berhenti setelah kegiatan yang sama | Perbaiki langkah itu, lalu uji ulang 2 orang. |

Keputusannya dicatat di `DECISIONS.md`.
