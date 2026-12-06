# 📊 Measured Results — Incident Log

[← Back to README](../README.md)

File-by-file numbers from all three verified LM Studio incidents. Every byte count below was measured with `Get-Content -AsByteStream` piped to `Where-Object { $_ -eq 0 }`, then `.Count` — the only check that exposes NUL corruption, because `ConvertFrom-Json` falsely reports NUL-filled files as VALID.

Reference PC: Windows 11, LM Studio 0.4.30. User folder `C:\Users\Arin-Mn\`.

---

## Incident 2 — 2026-11-30 ~01:15–01:22 PST, LM Studio

LM Studio showed the Rehydrated error after a couple of black screens caused by pushing the Qwen3.8-27B load settings too far (GPU offload / KV cache tuning). Four files in `.lmstudio\.internal\` were 100% NUL; two more were clean.

| File | Size (bytes) | NUL bytes | Status |
|---|---|---|---|
| `.internal\backend-preferences-v2.json` | 282 | 0 | Clean — left untouched |
| `.internal\internal-engine-index.json` | 572,842 | 572,842 | **100% NUL — renamed** |
| `.internal\model-index-cache.json` | 465,904 | 465,904 | **100% NUL — renamed** |
| `.internal\projects-registry.json` | 219 | 219 | **100% NUL — renamed** |
| `.internal\download-jobs-info.json` | 16 | 0 | Clean — left untouched |
| `.internal\ui-state\window-1.json` | 4,727 | 4,727 | **100% NUL — renamed** |

Outcome: the four files were renamed and LM Studio regenerated them on reopen. Full output: [docs/example-output.md](example-output.md).

## Incident 3 — 2026-12-03 23:55 to 2026-12-04 00:14 PST, LM Studio

LM Studio failed to start with the Rehydrated error after another PC crash / login hang. **12 files total** were corrupted: **1 conversation file + 11 files in `.internal\`**. All 12 were renamed with timestamped `.nul-corrupt-` suffixes and LM Studio recovered on reopen.

This incident is the proof of the key finding: a scan that only checks `conversations/` found 1 of the 12 files and missed the other 11. Python's `**` glob never descends into hidden folders, so `.internal/` must be named explicitly in every check.

A conversation file can be a casualty too: `1793522409400.conversation.json` was emptied and corrupted in an earlier crash and still needed fixing.

The per-file list for this incident was not recorded — only the total (12 files: 1 conversation file + 11 in `.internal\`). If the incident recurs, record the file-by-file table the same way as the 2026-11-30 incident above.

## Incident 4 — 2026-12-06 ~00:14 PST, LM Studio

LM Studio showed the Rehydrated error again. This run is the first live execution of this repo's `check-nul.ps1` (`pwsh -ExecutionPolicy Bypass -File C:/AI-Workspace/check-nul.ps1 -Rename`, script saved to `C:\AI-Workspace`). **15 files were 100% NUL and renamed** with timestamp `20261206-001402`; **14 more were clean** — the largest batch yet.

| File | Size (bytes) | NUL bytes | Status |
|---|---|---|---|
| `.internal\app-install-location.json` | 227 | 227 | **100% NUL — renamed** |
| `.internal\artifact-permissions-list.json` | 218 | 218 | **100% NUL — renamed** |
| `.internal\backend-preferences-v2.json` | 278 | 278 | **100% NUL — renamed** |
| `.internal\conversation-config.json` | 1,068 | 1,068 | **100% NUL — renamed** |
| `.internal\draft-model-compatibility-cache.json` | 2,772 | 2,772 | **100% NUL — renamed** |
| `.internal\http-server.json` | 58 | 58 | **100% NUL — renamed** |
| `.internal\internal-engine-index.json` | 718,011 | 718,011 | **100% NUL — renamed** |
| `.internal\last-synced-mcp-state.json` | 1,911 | 1,911 | **100% NUL — renamed** |
| `.internal\model-data.json` | 273 | 273 | **100% NUL — renamed** |
| `.internal\model-index-cache.json` | 132 | 132 | **100% NUL — renamed** |
| `.internal\persistent-extension-pack-state.json` | 398 | 398 | **100% NUL — renamed** |
| `.internal\projects-registry.json` | 219 | 219 | **100% NUL — renamed** |
| `.internal\single-downloads-info.json` | 42 | 42 | **100% NUL — renamed** |
| `.internal\ui-state\global.json` | 1,067 | 1,067 | **100% NUL — renamed** |
| `.internal\ui-state\window-1.json` | 4,795 | 4,795 | **100% NUL — renamed** |
| `.internal\asr-model-selection.json` | 187 | 0 | Clean — left untouched |
| `.internal\cli-pref.json` | 273 | 0 | Clean — left untouched |
| `.internal\download-jobs-info.json` | 16 | 0 | Clean — left untouched |
| `.internal\gguf-metadata-cache.json` | 363,853 | 0 | Clean — left untouched |
| `.internal\hardware-config.json` | 403 | 0 | Clean — left untouched |
| `.internal\historical-version-info.json` | 287 | 0 | Clean — left untouched |
| `.internal\http-server-config.json` | 267 | 0 | Clean — left untouched |
| `.internal\local-identity.json` | 20 | 0 | Clean — left untouched |
| `.internal\local-inference.json` | 89 | 0 | Clean — left untouched |
| `.internal\server-logs-state.json` | 53 | 0 | Clean — left untouched |
| `.internal\tts-model-selection.json` | 229 | 0 | Clean — left untouched |
| `conversations\1796270376210.conversation.json` | 481,140 | 0 | Clean — left untouched |
| `conversations\1796422888297.conversation.json` | 241,330 | 0 | Clean — left untouched |
| `conversations\1796427804355.conversation.json` | 290,426 | 0 | Clean — left untouched |

Outcome: the 15 corrupted files were renamed; the reopen after the renames is pending confirmation. Key points: all three conversation files were clean (no chat data lost), the 363 KB `gguf-metadata-cache.json` survived, and the biggest single loss was `internal-engine-index.json` (718,011 bytes, 100% NUL). Script output: `Renamed 15 corrupt file(s). Clean: 14. Reopen LM Studio — it regenerates the renamed files fresh.`

## Sister incident — 2026-11-28, Bionic

The first incident was Bionic, not LM Studio: four files in `C:\Users\Arin-Mn\.lmstudio\apps\bionic\.internal\` were 100% NUL (`backend-preferences-v2.json` 282 B, `internal-engine-index.json` 572,842 B, `model-index-cache.json` 430,922 B, `projects-registry.json` 844 B). It is documented in full in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix). Upstream issue lmstudio-ai/lmstudio-bug-tracker #2664, filed by ArinMn, is **closed**.

## Summary

| Incident | Date | Corrupted | Clean (checked) | Outcome |
|---|---|---|---|---|
| Bionic (sister repo) | 2026-11-28 | 4 files, 100% NUL | — | Renamed, Bionic recovered |
| LM Studio | 2026-11-30 | 4 files, 100% NUL | 2 files | Renamed, LM Studio recovered |
| LM Studio | 2026-12-03 – 2026-12-04 | 12 files (1 conversation + 11 in `.internal\`) | — | Renamed, LM Studio recovered |
| LM Studio | 2026-12-06 | 15 files, 100% NUL | 14 files | Renamed; reopen pending confirmation |

Total: 35 corrupted files renamed across four incidents, 0 files deleted, 3 confirmed recoveries (the 2026-12-06 reopen is pending confirmation).

---

[← Back to README](../README.md)
