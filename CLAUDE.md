# CLAUDE.md

Proyek: game Roblox "Studio Rental Tycoon" (working title). Tycoon solo-friendly dengan simulasi sinyal audio.

Sesi baru: baca `HANDOFF_LANJUTAN.md` dulu (status terakhir). Dokumen desain, berurutan: `HANDOFF.md` → `GDD.md` → `ROADMAP.md`. Aset 3D: `ART.md`. Peta: `MAP.md`.

## Aturan singkat
- Balas pemilik dalam bahasa Indonesia; kode dan identifier dalam Inggris.
- Jangan mengarang API Roblox; cek create.roblox.com/docs. Katakan jika tidak bisa memverifikasi.
- Server-authoritative. Validasi semua remote.
- Logika inti (`src/shared/signal`, ekonomi, kepuasan klien) berupa modul murni dengan tes.
- Angka balance di config, bukan hardcode. Skema data punya `version`.
- Satu milestone per cabang, commit kecil. Jangan membangun semuanya sekaligus.
- Jangan meminta/menyimpan kredensial Roblox. Jangan memakai nama band, logo, atau musik nyata.
- Catat keputusan di `DECISIONS.md`. Jika spesifikasi ambigu, tanyakan.
- Buat `PLAN.md` untuk milestone aktif sebelum menulis kode.

## Perintah (toolchain lewat Rokit, lihat DECISIONS.md D6; aktif setelah PLAN.md langkah 1)
- Sinkron ke Studio: `rojo serve`
- Tes: `lune run tests/run`
- Format: `stylua src tests tools` (cek: `stylua --check src tests tools`)
- Lint: `selene src tests tools`
- Simulator ekonomi: `lune run tools/pace` (jalankan setiap kali angka balance berubah)

Pemilik mulai dari nol: jelaskan langkah Studio satu per satu.
