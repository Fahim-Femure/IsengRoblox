# ProfileStore (vendored)

Save library for player data (DECISIONS.md D27 K4). Wrapped by `SaveService`; no other module
should require it directly.

| Field | Value |
|---|---|
| Source | https://github.com/MadStudioRoblox/ProfileStore |
| Author | loleris (MAD STUDIO) |
| Commit | `45c9847cbcf1fc260369c50eb335aba7c35aecdd` (main, fetched 2026-12-09) |
| Wally equivalent | `lm-loleris/profilestore@1.0.3` |
| File | `ProfileStore.luau`, 64,654 bytes, SHA-256 `ad43737203688b8e88cab34ebe8c483000c157e53bfb41e35f1b49ee89d0c95f` |
| License | Apache License 2.0 (`LICENSE`, unchanged) |

Rules:
- Do not edit `ProfileStore.luau`. To update it, replace the file from a newer commit and update this table.
- Not formatted or linted by the project tools (it lives outside `src/`).
- Rojo maps it to `ServerScriptService.ProfileStore` (server-only, never replicated to clients).
