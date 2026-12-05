# 📄 Example Output — Evidence from 2026-11-30

[← Back to README](../README.md)

The full real check output from the 2026-11-30 incident. LM Studio showed the Rehydrated error after a couple of black screens caused by pushing the Qwen3.8-27B load settings too far (GPU offload / KV cache tuning). The black screens zero-filled four JSON state files in `.lmstudio\.internal\`.

---

## The check, file by file

Commands were run one file at a time, in order, with results:

1. `backend-preferences-v2.json` → `0` (clean)
2. `internal-engine-index.json` → `572842` (100% NUL)
3. `model-index-cache.json` → `465904` (100% NUL)
4. `projects-registry.json` → `219` (100% NUL)
5. `download-jobs-info.json` → `0` (clean)
6. `ui-state\window-1.json` → `4727` (100% NUL)

| File | Size (bytes) | NUL bytes | Status |
|---|---|---|---|
| `.lmstudio\.internal\backend-preferences-v2.json` | 282 | 0 | Clean — left untouched |
| `.lmstudio\.internal\internal-engine-index.json` | 572,842 | 572,842 | **100% NUL — renamed** |
| `.lmstudio\.internal\model-index-cache.json` | 465,904 | 465,904 | **100% NUL — renamed** |
| `.lmstudio\.internal\projects-registry.json` | 219 | 219 | **100% NUL — renamed** |
| `.lmstudio\.internal\download-jobs-info.json` | 16 | 0 | Clean — left untouched |
| `.lmstudio\.internal\ui-state\window-1.json` | 4,727 | 4,727 | **100% NUL — renamed** |

## What the script prints for the same incident

```text
CLEAN    C:\Users\Arin-Mn\.lmstudio\.internal\backend-preferences-v2.json bytes=282
CORRUPT  C:\Users\Arin-Mn\.lmstudio\.internal\internal-engine-index.json bytes=572842 nul=572842
CORRUPT  C:\Users\Arin-Mn\.lmstudio\.internal\model-index-cache.json bytes=465904 nul=465904
CORRUPT  C:\Users\Arin-Mn\.lmstudio\.internal\projects-registry.json bytes=219 nul=219
CLEAN    C:\Users\Arin-Mn\.lmstudio\.internal\download-jobs-info.json bytes=16
CORRUPT  C:\Users\Arin-Mn\.lmstudio\.internal\ui-state\window-1.json bytes=4727 nul=4727

Found 4 corrupt file(s). Clean: 2. Re-run with -Rename to rename only the corrupt files (nothing is deleted).
```

## Files renamed, in order

1. `internal-engine-index.json` → `internal-engine-index.json.nul-corrupt-<timestamp>`
2. `model-index-cache.json` → `model-index-cache.json.nul-corrupt-<timestamp>`
3. `projects-registry.json` → `projects-registry.json.nul-corrupt-<timestamp>`
4. `ui-state\window-1.json` → `window-1.json.nul-corrupt-<timestamp>`

## After reopening

LM Studio regenerated the four files fresh and the Rehydrated error was gone. No chat history, models, or settings were lost — those live elsewhere (conversations in `.lmstudio\conversations\`, settings in `settings.json`, models in `.lmstudio\models\`). Only window layout and open tabs reset (from `window-1.json`).

**If a file has any NUL bytes at all, or is empty, rename it — do not load the app on top of it.**

---

[← Back to README](../README.md)
