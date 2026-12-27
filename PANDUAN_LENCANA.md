# PANDUAN LENCANA (badge Roblox)

Untuk pemilik. Pencapaian sudah berjalan di game (jendela **Quests**, baris **Achievements**). Lencana hanya tambahan: pemain juga melihatnya di profil Roblox mereka. Selama nomornya kosong, tidak ada yang rusak dan Roblox tidak pernah dipanggil.

Langkah diambil dari dokumentasi Roblox (`production/publishing/badges`, dibaca 27 Des 2026). Kalau tampilannya berbeda, berhenti dan tanyakan.

**Syarat:** game sudah diterbitkan (`PANDUAN_ROBUX.md` bagian 1).

**Biaya:** 5 lencana gratis per 24 jam (GMT), selebihnya 100 Robux per lencana. Jadi buat 5 hari ini, 5 besok, dan 1 lusa. Jangan bayar.

## Langkah untuk setiap lencana
1. Buka [Creator Dashboard](https://create.roblox.com/dashboard/creations), arahkan mouse ke gambar game, klik **⋯**, lalu **Create Badge**.
2. Isi **Name** dan **Description** dari tabel di bawah. Gambar boleh dilewati dulu; bisa ditambahkan kapan saja (512 × 512, dipotong bulat).
3. Biarkan **Badge is Enabled** menyala, lalu klik **Create Badge**.
4. Di halaman **Engagement → Badges**, arahkan mouse ke lencananya, klik **⋯**, lalu **Copy Asset ID**.
5. Kirim nomornya ke Claude. Claude mengisinya di `src/shared/config/achievements.luau`. Nomor lencana tidak rahasia.

| Kunci di config | Name | Description |
|---|---|---|
| `first_session` | Opening Night | Finish your first session. |
| `sessions_100` | House Band | Finish 100 sessions. |
| `sessions_1000` | Never Quiet | Finish 1,000 sessions. |
| `regulars` | Familiar Faces | Have 5 regulars in one city. |
| `superfan` | Number One Fan | Play 20 great sessions with one client. |
| `pro_studio` | Going Pro | Build a Pro Studio. |
| `special_band` | Backstage | Have a special band visit you. |
| `special_bands` | Guest List | Meet 5 different special bands. |
| `collector` | Collector | Own 3 pieces of band gear. |
| `on_the_road` | On the Road | Move to another city. |
| `world_tour` | World Tour | Play in all 4 cities. |

Pemain yang sudah mencapai sesuatu sebelum lencananya ada akan mendapatkannya saat masuk berikutnya.
