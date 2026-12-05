# 📊 Measured Results — Incident Log

[← Back to README](../README.md)

File-by-file numbers from both verified LM Studio incidents. Every byte count below was measured with `Get-Content -AsByteStream` piped to `Where-Object { $_ -eq 0 }`, then `.Count` — the only check that exposes NUL corruption, because `ConvertFrom-Json` falsely reports NUL-filled files as VALID.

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

## Sister incident — 2026-11-28, Bionic

The first incident was Bionic, not LM Studio: four files in `C:\Users\Arin-Mn\.lmstudio\apps\bionic\.internal\` were 100% NUL (`backend-preferences-v2.json` 282 B, `internal-engine-index.json` 572,842 B, `model-index-cache.json` 430,922 B, `projects-registry.json` 844 B). It is documented in full in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix). Upstream issue lmstudio-ai/lmstudio-bug-tracker #2664, filed by ArinMn, is **closed**.

## Summary

| Incident | Date | Corrupted | Clean (checked) | Outcome |
|---|---|---|---|---|
| Bionic (sister repo) | 2026-11-28 | 4 files, 100% NUL | — | Renamed, Bionic recovered |
| LM Studio | 2026-11-30 | 4 files, 100% NUL | 2 files | Renamed, LM Studio recovered |
| LM Studio | 2026-12-03 – 2026-12-04 | 12 files (1 conversation + 11 in `.internal\`) | — | Renamed, LM Studio recovered |

Total: 20 corrupted files renamed across three incidents, 0 files deleted, 3 recoveries.

---

[← Back to README](../README.md)
