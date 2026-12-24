# PLAYTEST M1 — Lembar uji vertical slice

> **Sudah diganti oleh `PLAYTEST_M2.md` (D45).** Disimpan sebagai catatan.

Tujuan (ROADMAP M1): **pemain baru bisa bermain 15 menit tanpa bantuan dan paham tujuannya.**

Build M1 sudah memuat sistem kabel M0, jadi lembar ini sekaligus menjawab gerbang M0 (Q3–Q5 di bawah). Tidak perlu menjalankan `PLAYTEST_M0.md` secara terpisah.

Uji ke **3–5 orang** yang belum pernah melihat game ini. Satu orang per sesi, sekitar 20 menit.

---

## 1. Persiapan (sekali)
1. Buka terminal di folder proyek, lalu jalankan `rojo serve`.
2. Buka place **Rent The Studio** di Roblox Studio. Di panel Rojo klik **Connect**, lalu **Accept** kalau diminta.
   - Kalau panel Rojo menampilkan `WebSocket error`, server Rojo berhenti. Jalankan lagi `rojo serve`, klik **Okay**, lalu **Connect**.
3. Buka **Window → Output**, lalu klik ikon sapu untuk mengosongkan isinya.
4. Minimal satu penguji memakai tampilan HP: menu **Test → Device Simulator**, pilih HP, posisi mendatar. Lebih baik lagi HP sungguhan lewat publish privat.

### Simpan data: matikan dulu sebelum menguji orang
Penyimpanan asli sudah diuji dan lulus (24 Des 2026, lihat `PLAN_M1.md`).

Selama **Enable Studio Access to API Services** aktif, progres tersimpan ke akun Roblox yang sedang dipakai di Studio. Penguji kedua akan melanjutkan permainan penguji pertama, dan tutorialnya tidak muncul lagi. Jadi sebelum playtest di Studio:
1. Buka **File → Experience Settings → Security**.
2. Matikan **Enable Studio Access to API Services**, lalu **Save**.
3. Tekan Play. Baris `[ProfileStore]: Roblox API services unavailable` harus muncul, dan permainan mulai dari memilih plot.

Dengan begitu setiap Play mulai dari nol. Jangan tekan Stop di tengah sesi, karena progres penguji itu hilang.

Sebelum diuji lewat publish: atur jumlah pemain maksimum per server ke **6**, karena satu server hanya punya 6 plot.

## 2. Saat sesi berjalan
**Yang diucapkan ke penguji (persis, jangan ditambah):**
> "Ini game mengelola studio musik. Main saja seperti biasa selama 15 menit. Bicaralah keras-keras apa yang kamu pikirkan. Saya tidak boleh membantu."

- Jangan menunjuk atau menjelaskan. Kalau ditanya, jawab: "Menurutmu bagaimana?"
- Kalau penguji buntu **3 menit**, catat langkah tutorialnya, lalu boleh berkata: "Coba baca kotak biru di atas."
- Perhatikan khusus: apakah penguji menemukan tombol **Wire**, dan apakah ia menarik kabel atau mengetuk colokan (D34).
- Perhatikan juga: apakah memilih plot terasa jelas, dan apakah membeli serta memasang 5 alat terasa seru atau terlalu panjang (D35).
- Perhatikan juga: apakah penguji menemukan tombol **Gear**, bisa memutar alat, dan mencoba menata ulang studionya tanpa disuruh (D36).
- Perhatikan juga: apakah penguji menemukan tombol **Music Store** dan **Back to studio**, dan apakah ia membeli lewat kartu barang atau lewat **Browse** (D37).
- Setelah 15 menit tanyakan: **"Menurutmu tujuan game ini apa?"** Catat jawabannya persis.

**Tercatat otomatis di Output** (baris `[Playtest]`):
- `has plot N at N s` — berapa lama penguji memilih plot.
- `first purchase N s after getting the plot` — target 30–60 detik.
- `first connection at N s` dan `all set ... at N s, signal N`.
- `finished the tutorial`.
- `SUMMARY ...` saat Play dihentikan.

Klik kanan di Output → Select All → Copy, lalu simpan per penguji sebelum sesi berikutnya.

## 3. Wawancara (skala 1–5, 1 = sangat tidak setuju)
1. Saya paham apa yang harus saya lakukan.
2. Saya tahu kenapa bayaran klien bisa besar atau kecil.
3. Menyambung kabel terasa memuaskan. *(gerbang M0)*
4. Menyambung kabel terasa seperti pekerjaan yang membosankan. *(gerbang M0)*
5. Mencolok kabel daya terasa merepotkan. *(keputusan K2)*
6. Menunggu sesi 20 detik terasa terlalu lama.
7. Saya ingin membuka studio berikutnya.
8. Saya mau main lagi besok.

Pertanyaan terbuka: bagian paling membingungkan? Paling seru? Satu hal yang ingin diubah?

## 4. Tabel hasil

| # | Perangkat | Beli pertama (dtk) | Sambungan pertama (dtk) | All set (dtk) | Tutorial tamat (menit) | Cash dan Rep di menit 15 | Buntu di langkah | Tujuan game menurut penguji | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Q8 | Catatan |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | | | | | | | | | | |
| 2 | | | | | | | | | | | | | | | | | |
| 3 | | | | | | | | | | | | | | | | | |
| 4 | | | | | | | | | | | | | | | | | |
| 5 | | | | | | | | | | | | | | | | | |

## 5. Cara membaca hasil

| Hasil | Keputusan |
|---|---|
| ≥ 80% tamat tutorial tanpa bantuan dan bisa menyebut tujuan game | Kriteria utama M1 lulus. |
| ≥ 80% sambungan pertama < 2 menit setelah klien diterima, rata-rata Q3 ≥ 4 dan Q4 ≤ 2 | Gerbang M0 lulus. |
| Q4 tinggi atau Q3 rendah | Sederhanakan penyambungan sebelum M2. |
| Rata-rata Q5 ≥ 4 | Ubah `economy.autoPower` menjadi `true` (K2). |
| Beli pertama di luar 30–60 detik | Setel ulang teks tutorial atau harga awal. |
| Rata-rata Q6 ≥ 4 | Pendekkan `sessionSeconds` atau beri kegiatan selama sesi. |
| Banyak yang buntu di langkah yang sama | Perbaiki langkah itu, lalu uji ulang 2 orang. |

Kirim tabel ini (atau fotonya) ke sesi utama. Keputusannya dicatat di `DECISIONS.md`.
