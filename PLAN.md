# PLAN — Milestone 0: Prototipe sinyal

Cabang: `m0-signal-prototype`. Rujukan: `ROADMAP.md` M0, `GDD.md` bagian 3, `DECISIONS.md` D1–D6.

**Pertanyaan yang dijawab M0:** apakah menyambung sinyal itu menyenangkan dan mudah dipahami?

Pemilik mulai dari nol, jadi setiap langkah punya bagian **"Yang Anda lakukan"** bila ada pekerjaan di luar repo (instalasi, Studio).

---

## Langkah

### 1. Toolchain
- Pasang Rokit. Lalu `rokit init`, dan `rokit add` untuk Rojo, StyLua, Selene, Lune. Versi diverifikasi saat itu dan dicatat di `rokit.toml`.
- Buat `default.project.json`, `stylua.toml`, `selene.toml`, `.gitignore`.
- **Yang Anda lakukan:** setujui unduhan Rokit; pasang plugin Rojo di Studio (dijelaskan langkah demi langkah saat itu).
- Selesai jika: `rojo --version`, `stylua --version`, `selene --version`, `lune --version` jalan di terminal proyek.

### 2. Spike `require` (risiko teknis pertama)
- Satu modul kecil di `src/shared/signal/`, di-`require` oleh skrip Lune dan oleh skrip di Studio.
- Verifikasi di dokumentasi resmi apakah `require` dengan string path didukung Roblox. Jika tidak, pakai pola loader yang menyuntikkan dependensi.
- Selesai jika: modul yang sama jalan di Lune dan di Studio (lewat `rojo serve`) tanpa diubah.

### 3. Runner tes
- `tests/run.luau`: menemukan file `*.spec.luau`, menjalankannya, mencetak ringkasan, dan keluar dengan kode ≠ 0 jika ada yang gagal.
- Selesai jika: `lune run tests/run` lulus dengan satu tes contoh dan gagal dengan tes yang sengaja salah.

### 4. Tipe dan config
- `src/shared/types.luau`: `Device`, `Port`, `Cable`, `Connection`, `ConnectorType`, `SignalClass`.
- `src/shared/config/`: `devices.luau`, `cables.luau`, `levelMatch.luau`, `power.luau`.
- Isi M0:
  - mic dinamis
  - gitar
  - amp (in INSTRUMENT, Line Out LINE)
  - mixer 4ch (2 input MIC/XLR, 2 input LINE/TRS, 1 main out)
  - power strip 4 soket
  - kabel XLR dan TS, masing-masing basic dan premium
  - kabel TRS basic
- Tes: setiap entri config valid (port unik, konektor dikenal, nilai dalam rentang).

### 5. Aturan sambungan (GDD 3.3, D1, D3)
- `src/shared/signal/Rules.luau`: `canConnect(graph, fromPort, toPort, cable) -> { ok, errors: {Code}, warnings: {Code}, levelFactor }`.
- Kode: `DIRECTION_INVALID`, `CONNECTOR_MISMATCH`, `PORT_OCCUPIED`, `LEVEL_MISMATCH` (warning), `SPEAKER_TO_NON_SPEAKER` (error), `NO_POWER`, `POWER_OVERLOAD`, `SAME_DEVICE`, `CYCLE`.
- Tes: satu kasus lulus dan satu kasus gagal untuk setiap kode.

### 6. Graf dan skor (GDD 3.4)
- `src/shared/signal/Graph.luau`: tambah dan hapus sambungan, cari jalur dari sumber ke output.
- `src/shared/signal/Score.luau`: `pathScore(path)`, `studioSignalScore(paths, weights)`. `roomFactor = 1` di M0.
- Tes: angka diperiksa manual. Contoh: mic 0.85 × XLR basic (1 − 0.15) × mixer × level 1.0. Juga jalur putus, alat tanpa daya, dan bobot vokal.

### 7. Hint
- `src/shared/signal/Hints.luau`: dari keadaan graf dan kebutuhan klien dummy, hasilkan "langkah berikutnya" (dasar tombol "Sarankan sambungan").
- Tes: dari ruangan kosong, urutan hint membawa ke kebutuhan yang terpenuhi.

### 8. Ruangan di Studio dan server
- `src/server/services/SignalService.luau`:
  - menyimpan graf per pemain;
  - menerima intent `RequestConnect` / `RequestDisconnect`;
  - memvalidasi tipe argumen, kepemilikan, dan rate limit;
  - memanggil `Rules`, lalu mengirim state kembali ke klien.
- Ruangan diisi part sederhana (blok berwarna) dengan port. Model 3D sungguhan menyusul.
- **Yang Anda lakukan:** jalankan `rojo serve`, sambungkan plugin, tekan Play.

### 9. UI penyambungan (klien)
- `src/client/controllers/WiringController.luau`:
  - tap port, lalu tap port tujuan;
  - port yang cocok menyala;
  - kabel digambar di klien;
  - pesan error/warning ditampilkan dari kode penyebab.
- Warna + bentuk per konektor. Target sentuh ≥ 44 px.
- Satu klien dummy (Solo Acoustic: 1 mic + gitar) dan indikator kualitas sinyal (merah/kuning/hijau + angka).

### 10. Playtest dan keputusan
- Uji ke 3–5 orang. Catat waktu sampai sambungan pertama (target < 2 menit tanpa penjelasan lisan).
- Catat juga apakah colok daya terasa seperti pekerjaan (D3).
- Keputusan lanjut / sederhanakan / ubah arah dicatat di `DECISIONS.md`.

---

## Status (2026-12-07)
- Langkah 1 selesai (toolchain).
- Langkah 2 setengah: string require jalan di Lune. Di Roblox, path-nya sesuai dokumentasi `require` (`./` = `script.Parent`), tetapi belum dicoba di Studio. Pemeriksaannya ada di `src/server/init.server.luau`: saat Play, Output harus menampilkan `Signal self-check OK`.
- Langkah 3–7 selesai: 37 tes lulus, lint dan format bersih. Uji mutasi (sengaja merusak dua aturan) membuat 7 tes gagal, jadi tes benar-benar menangkap kesalahan.
- Penyesuaian terhadap rencana awal:
  - Data daya (`powerDraw`, `powerCapacity`) disimpan di `devices.luau`; tidak ada file `power.luau`.
  - Modul tambahan: `Catalog` (lookup + validasi) dan `Wiring` (menerapkan intent setelah dicek `Rules`).
  - Kode `UNKNOWN_*` dan `LEVEL_INCOMPATIBLE` ditambahkan. `NO_POWER` menjadi alasan jalur putus (`PathResult.breakReason`), bukan penolakan sambungan: kabel boleh dipasang sebelum alat diberi daya.
  - Sinyal berakhir di mixer (`isSink`). `main_out` belum dipakai di M0.
- Berikutnya: langkah 8–9 (ruangan di Studio, `SignalService`, UI penyambungan).

## Status (2026-12-09)
- **D11.5 diterapkan:** mixer meneruskan sinyal lewat `main_out` ke `speaker_small` (kind `output`, `isSink`). Tes ditambah untuk `main_out` terbuka, speaker tanpa daya, dan dua sumber yang berbagi satu output. Total 40 tes lulus.
- **Langkah 8 (kode selesai, belum diuji di Studio):**
  - `src/server/services/SignalService.luau`: satu graf per pemain; remote dibuat server (`shared/Remotes.luau`); validasi `Guard.id`, rate limit, cek jarak (`maxReach`), dan daftar kabel yang diizinkan; snapshot dikirim ke klien setelah setiap aksi.
  - `src/server/lib/RoomBuilder.luau`: ruangan dari blok sesuai `shared/config/m0Room.luau`. Port diberi warna + bentuk per konektor dan cincin terang (ART §4).
  - Bootstrap dua fase di `init.server.luau`.
- **Langkah 9 (kode selesai, belum diuji di Studio):**
  - `src/client/controllers/WiringController.luau`: tap port lalu tap port tujuan (tap dibedakan dari geser kamera); port yang cocok diberi kotak hijau, yang cocok dengan peringatan kuning; tap dua kali pada port yang terpakai mencabut kabel; kabel digambar sebagai `Beam`; prediksi lokal memakai `Rules` bersama, tetapi server yang memutuskan.
  - `src/client/controllers/HudController.luau`: kartu klien, bar skor sinyal, status per alat, baris pesan, tombol "Suggest connection" dan "Cable: Basic/Premium" (target sentuh ≥ 48 px).
  - Teks UI berbahasa Inggris (GDD 10.3), dari `shared/config/messages.luau`.
- Lint, format, dan `rojo build` bersih.
- **Belum terverifikasi:** semua perilaku di Studio, termasuk string require di Roblox (langkah 2), posisi kamera dan karakter, ukuran label, dan HUD di HP.
- Ditunda: kabel yang menyala sesuai skor (D8), suara klik, dan model final.

## Status (2026-12-09, uji di Studio)
Diuji langsung di Roblox Studio (Play solo, viewport desktop) oleh sesi utama:
- **Langkah 2 selesai:** string require jalan di Roblox; server mencetak `Signal self-check OK`, tanpa error dari kode proyek.
- **Alur lengkap lulus:** sambungan dari ruangan kosong sampai "All set!".
  - Skor yang tampil cocok dengan tes: Mic 59, Gitar 46, total 55.
  - Cabut kabel dengan tap dua kali: skor turun ke 15.
  - Sambung ulang memakai kabel Premium: Mic naik ke 66, total 59.
  - Tombol Suggest, peringatan "no power", dan tombol View (Rack/Free) semuanya bekerja.
- **Bug yang ditemukan dan diperbaiki saat uji:**
  - Port tidak ter-highlight karena StreamingEnabled: port belum ada saat klien memindai ruangan. Klien kini memperbarui daftar port saat part masuk atau keluar, dan model alat di-stream secara Atomic.
  - Port terlalu kecil dan label bertumpuk: ukuran port 0.7 → 1; label port hanya muncul saat port dipilih atau ditawarkan sebagai tujuan.
  - Tombol HUD bertumpuk di layar pendek: tombol kini disusun vertikal di kanan bawah.
  - Karakter menutupi rak: ditambah **Rack view** (kamera tetap di depan rak, karakter transparan) sebagai tampilan awal, dengan tombol pindah ke Free view.
  - Hint selalu menyebut kabel Premium: kini menyebut kabel sesuai pilihan Basic/Premium.
- **Belum diuji:** layar HP (Device Emulator), dan playtest ke 3–5 orang (langkah 10).
- **Catatan:** viewport Studio yang kecil membuat kartu HUD terasa besar. Di layar penuh dan di HP perlu dicek lagi.

## Kriteria selesai M0
- `lune run tests/run` lulus. Semua aturan sambungan dan perhitungan skor punya tes.
- `selene src tests` bersih, `stylua --check src tests` bersih.
- `rojo serve` tersinkron ke Studio tanpa error.
- Satu ruangan bisa dimainkan: sambung mic dan gitar, kualitas sinyal tampil dan berubah sesuai kabel.
- Hasil playtest tercatat.

## Di luar M0
Ekonomi, toko, save, klien sungguhan, plot, model 3D final, audio. Semua itu masuk M1+.

## Urutan sesi kerja
Langkah 1–3 → laporan. Langkah 4–7 (logika murni, tanpa UI) → laporan. Langkah 8–9 → laporan dan instruksi uji di Studio. Langkah 10 dikerjakan pemilik.
