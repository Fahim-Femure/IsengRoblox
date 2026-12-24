# PLAYTEST M0 — Lembar uji prototipe sinyal

> **Sudah diganti oleh `PLAYTEST_M2.md` (D45).** Disimpan sebagai catatan.

Tujuan (ROADMAP M0): menjawab **"apakah menyambung sinyal itu menyenangkan dan mudah dipahami?"**

Kriteria lulus:
- Pemain baru menyelesaikan **sambungan pertama tanpa penjelasan lisan dalam < 2 menit**.
- Pemilik menilai: "sambungan terasa memuaskan, bukan pekerjaan."

Uji ke **3–5 orang** yang belum pernah melihat game ini. Satu orang per sesi, sekitar 10 menit.

---

## 1. Persiapan (sekali sebelum sesi pertama)
1. Jalankan `rojo serve`, buka Studio, buka place Baseplate, lalu klik Connect di plugin Rojo.
2. Buka **Window → Output**, lalu klik ikon sapu di Output untuk mengosongkan isinya.
3. Siapkan stopwatch HP dan salinan tabel di §4.
4. Kalau ada HP atau tablet, minta minimal 1 penguji memakai **Device Emulator** (tab Test) dengan preset HP. Lebih baik lagi kalau game di-publish privat dan dimainkan di HP asli.

## 2. Saat sesi berjalan
**Yang Anda ucapkan ke penguji (persis, jangan ditambah):**
> "Ini prototipe game studio musik. Ada klien yang mau main musik. Coba buat studionya siap dipakai. Bicaralah keras-keras apa yang kamu pikirkan. Saya tidak boleh membantu."

**Aturan pengamat:**
- Jangan menunjuk, menjelaskan, atau memberi petunjuk. Kalau penguji bertanya, jawab: "Menurutmu bagaimana?"
- Jika penguji benar-benar buntu selama **3 menit**, catat "buntu" di tabel, lalu baru boleh berkata: "Coba tombol di kanan bawah."
- Tekan Play, lalu mulai stopwatch saat penguji pertama kali menyentuh mouse.
- Catat ucapan penguji yang menarik, terutama saat bingung, kesal, atau senang.

**Yang dicatat otomatis di Output** (baris `[Playtest]`):
- `first connection at X s`: waktu sampai sambungan pertama berhasil.
- `all set ... at X s, signal N`: waktu sampai klien terlayani penuh, beserta skor sinyalnya.
- `SUMMARY ...`: muncul saat penguji keluar. Saat Play dihentikan, baris ini bisa tidak sempat tercetak, jadi salin dua baris di atas sebelum menekan Stop.
- Catatan: tap yang sudah ditolak di sisi pemain (misalnya colokan tidak cocok) tidak masuk hitungan error server. Kesalahan seperti itu dicatat manual.

**Tugas lanjutan** (setelah "all set" atau setelah 8 menit):
1. "Coba buat suara mic-nya lebih bagus." Amati apakah penguji menemukan tombol **Cable: Premium**, lalu mencabut dan memasang ulang kabel.
2. "Coba lepaskan kabel gitar." Amati apakah penguji menemukan cara tap dua kali.

## 3. Wawancara singkat setelah main (skala 1–5, 1 = sangat tidak setuju)
1. Saya paham apa yang harus saya lakukan.
2. Saya tahu port mana yang bisa disambung ke mana.
3. Menyambung kabel terasa memuaskan.
4. Menyambung kabel terasa seperti pekerjaan yang membosankan.
5. Mencolok kabel daya (power strip) terasa merepotkan. *(Pertanyaan keputusan D3.)*
6. Bar "Signal" membuat saya ingin mendapat skor lebih tinggi.
7. Saya ingin terus main kalau ada klien berikutnya.

Pertanyaan terbuka:
- Bagian mana yang paling membingungkan?
- Bagian mana yang paling seru?
- Kalau bisa mengubah satu hal, apa itu?

## 4. Tabel hasil (satu baris per penguji)

| # | Usia / pengalaman game | Perangkat | Sambungan pertama (detik) | All set (detik) | Skor akhir | Pakai Suggest? | Temukan Premium? | Temukan cabut kabel? | Buntu? | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Catatan / kutipan |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | | | | | | | | | | |
| 2 | | | | | | | | | | | | | | | | | |
| 3 | | | | | | | | | | | | | | | | | |
| 4 | | | | | | | | | | | | | | | | | |
| 5 | | | | | | | | | | | | | | | | | |

## 5. Cara membaca hasil (keputusan setelah M0)
| Hasil | Keputusan |
|---|---|
| ≥ 80% penguji sambungan pertama < 2 menit, rata-rata Q3 ≥ 4 dan Q4 ≤ 2 | **Lanjut ke M1.** |
| Sambungan pertama lambat, tapi Q3 tinggi | Perbaiki onboarding (tutorial, petunjuk awal), lalu uji ulang 2–3 orang. |
| Q4 tinggi (terasa pekerjaan) atau Q3 rendah | **Sederhanakan**: kurangi langkah, otomatiskan sebagian (D3, auto-patch). Uji ulang. |
| Rata-rata Q5 ≥ 4 | Daya tersambung otomatis di M1 (sesuai D3). |
| Tidak ada yang paham meski dengan petunjuk | Ubah arah sistem sinyal. Diskusikan sebelum M1. |

Setelah selesai, kirim tabel ini (atau fotonya) ke sesi utama. Keputusannya dicatat di `DECISIONS.md`.
