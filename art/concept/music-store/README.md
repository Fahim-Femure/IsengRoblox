# Music Store — ringkasan desain

Untuk sesi utama. Asal: `HANDOFF_MUSIC_STORE.md` (D36). Semua lembar disetujui pemilik pada 24 Des 2026, termasuk warna "band", interior, perabot, UI, dan alur.

- **Cabang:** `art-2d-concepts`, belum di-push.
- **Sumber:** bagian `STORE*` dan `store*` di `art/concept/_tools/gen.mjs`. Jalankan `node gen.mjs` untuk membuat ulang semua SVG.
- **Figma:** halaman [Music Store](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=103-2).

## Lembar

| # | Isi | File | Figma |
|---|---|---|---|
| 1 | Denah lahan dan toko, letak di server | `store_plan.svg` | [Denah](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-2) |
| 2a | Tampak luar 3/4 siang | `store_exterior.svg` | [Siang](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-570) |
| 2b | Tampak depan dan samping, siang dan malam; 3/4 malam | `store_views.svg` | [Depan, samping, malam](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-7666) |
| 3 | Interior dari pintu dan tiap section | `store_interior.svg` | [Interior](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-26253) |
| 4 | Perabot: ukuran dan target segitiga | `store_furniture.svg` | [Perabot](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=105-24389) |
| 5 | UI: semua keadaan kartu, label dunia, tombol | `store_ui_states.svg` | [Keadaan UI](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-3735) |
| 5 | UI: 8 layar HP 844 × 390 dan 8 layar desktop 1366 × 768 | `ui/*.svg` | frame "5 · UI HP" dan "5 · UI Desktop" |
| 6 | Alur belanja | `store_flow.svg` | [Alur](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-16770) |
| 7 | Tabel mesh: nama, ukuran, jumlah, segitiga, posisi, putar | `store_mesh_table.svg` | [Tabel mesh](https://www.figma.com/design/h9bynxGYFJZlfNpNgV0Jow?node-id=107-298) |

## Ukuran utama (stud)

Koordinat lahan: x = kiri → kanan dilihat dari jalan, z = kedalaman dari tepi jalan. Asal di sudut kiri depan lahan. Letak di D25: x 0–64, z 68–132.

| Bagian | Ukuran | Posisi (x, z) |
|---|---|---|
| Lahan | 64 × 64 | 0, 0 |
| Halaman depan | 64 × 16 | 0, 0 |
| Titik teleport | 8 × 8 | 28, 2 |
| Bangunan (dinding 16, fasad 20, atap kaca sampai 19,6) | 56 × 44 | 4, 16 |
| Pintu | lebar 12, tinggi 12 | 26, 16 |
| 1 Guitars | 8 × 24 | 5, 20 |
| 2 Microphones | 8 × 12 | 51, 20 |
| 3 Mixers & Amps | 32 × 11 | 16, 48 |
| 4 Speakers | 8 × 12 | 51, 32 |
| 5 Cables & Power (meja tengah) | 16 × 8 | 24, 32 |
| 6 Decor | 11 × 15 | 5, 44 |
| 7 Coming soon (Drums, Keys) | 11 × 15 | 48, 44 |

Lorong tersempit 8, lorong utama 18.

## Warna

| Bagian | Palet |
|---|---|
| Fasad, tepi atap, plint | P00 Charcoal |
| Dinding | P12 Brick |
| Piping, bingkai, lampu | P08 Amber; malam menyala G00 |
| Panel nama, papan section | P04 Cream |
| Lantai | P06 Oak |
| Aksen section 1–7 | P06, P11, P14, P05, P02, P12, P13 |

Warna konektor (ART.md §4) tidak dipakai. Jarak warna aksen ke warna konektor terdekat minimal ΔE 23.

## Keputusan desain yang perlu diketahui

- Tombol HUD **Shop** diganti **Music Store** di tempat yang sama. Di toko tombol itu menjadi **Back to studio**.
- Panel section di HP memakai tab ikon tegak di kiri dan menampilkan Cash serta Reputation sendiri, karena panel menutupi dompet HUD. Area joystick dan tombol lompat tetap kosong.
- Kartu barang mendatar di HP dan tegak di desktop. Pembelian lewat kartu; kasir hanya hiasan.
- **Atap** (diminta dan disetujui pemilik): tepi padat selebar 4 di atas perabot, tengahnya kaca pelana 48 × 36. Tidak ada balok di atas lorong. Dinding naik dari 12 ke 16 supaya kamera orang ketiga punya ruang.
- Papan Cables & Power menempel di muka depan meja, supaya tidak menutupi section belakang.
- Dari pintu, papan Microphones baru terlihat saat kamera menoleh ke kanan.

## Diputuskan pemilik (24 Des 2026)

1. Halte klien barat (D25, 16 × 6 di 46, 114) dipindah ke sisa plaza di selatan toko. Nilai awal posisi D25: 46, 136. Klien keluar ke jalan lewat celah 8 stud antara lahan toko dan plot 4 (x 64–72).
2. Toko kecil 12 × 12 di lobi plot (D25, D35) dihapus. Pemain hanya berbelanja di Music Store.

## Belum dicatat atau belum diuji

1. Toko ini sudah dibangun di game (D36, D37 di `DECISIONS.md`); kalau berbeda dari desain ini, yang berlaku D37.
2. Badan jalan di game sekarang sepanjang 932 stud dan melewati tempat toko. Jalan perlu berhenti di tepi lahan (D25 x 64).
3. Diuji di greybox: kamera saat melewati pintu (fasad melintang mulai tinggi 12), kamera terhadap atap kaca (tidak boleh tersentak saat zoom jauh), dan keterbacaan label harga di HP sungguhan.
