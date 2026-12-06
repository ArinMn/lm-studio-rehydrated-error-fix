# 📜 Fix History — Incident Log

[← Back to README](../README.md)

Incident history — what broke, what changed, why. The fix itself has not changed since the first incident: byte-check, rename only, never delete, reopen. What changed is what we learned about where the corruption hides.

---

## 2026-11-28 — Bionic, 4 files in `apps\bionic\.internal\`

Bionic failed to start with the Rehydrated error after a PC crash / login hang. Four files in `C:\Users\Arin-Mn\.lmstudio\apps\bionic\.internal\` were 100% NUL: `backend-preferences-v2.json` (282 B), `internal-engine-index.json` (572,842 B), `model-index-cache.json` (430,922 B), `projects-registry.json` (844 B). The window-state file `window-2147483646.json` and all six of its `.bak` files were also completely NUL-filled (0 non-zero bytes out of 4,015).

The same session ruled out the VC++ runtime, Serena and all MCP servers, the current `window-1.json` and `global.json` (both valid), `projects-registry.json` (valid, 1,040 bytes), the SQLite databases (integrity `ok`), and disk health. The fix was posted to upstream issue lmstudio-ai/lmstudio-bug-tracker #2664, now closed. This incident is documented in full in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

**Learned:** `ConvertFrom-Json` falsely reports NUL-filled files as VALID. Only byte-level NUL counting exposes the corruption. Never trust a single validity check.

## 2026-11-29 — A different crash (not NUL-related)

LM Studio failed to launch with `TypeError: Cannot read properties of null (reading 'get')`, caused by `window-1.json` holding `"latestPath": "/developer/docs"`. Fixed by renaming `window-1.json`. Recorded here so the two failures are not confused: not every startup failure is NUL corruption.

The same evening, switching LM Studio from 0.4.30-beta to Stable fixed a llama-server stack buffer overrun (exit 3221226505) for lmstudio-community models; Qwen3.8-27B then loaded on Stable at context 8192, GPU offload 20, baseline 5.04 tok/sec.

## 2026-11-30 ~01:15–01:22 PST — LM Studio, 4 files in `.internal\`

LM Studio showed the Rehydrated error after black screens caused by pushing the Qwen3.8-27B load settings too far. Four files in `.lmstudio\.internal\` were 100% NUL (see [docs/measured-results.md](measured-results.md)); two more were clean and left untouched. All four were renamed with timestamped `.nul-corrupt-` suffixes and LM Studio regenerated them on reopen.

**Learned:** the manual commands that survive copy-paste from chat — nested `Join-Path`, plain cmdlets only, no single-letter `$` variables, PowerShell 7 `-AsByteStream`. The bulk `Select-Object` check, the `-eq` array comparison, and the `foreach` loop with custom variables all failed when pasted.

## 2026-12-03 23:55 – 2026-12-04 00:14 PST — LM Studio, 12 files

LM Studio failed to start with the Rehydrated error after another PC crash / login hang. **12 files total** were corrupted: 1 conversation file + 11 in `.internal\`. All 12 were renamed and LM Studio recovered. A conversation file, `1793522409400.conversation.json`, had been emptied and corrupted in an earlier crash and still needed fixing.

**Learned:** Python's `**` glob never descends into hidden folders, so a scan that only checks `conversations/` never sees `.internal/` — and `.internal/` held 11 of the 12 files. Name the `.internal` paths explicitly. Also flag empty files and any file with any NUL byte, not just 100% NUL.

## v1.0 — 2026-12-05

First public release of this repo: the `check-nul.ps1` script (check + rename, never delete, LM Studio paths), the full diagnostic playbook in `docs/`, and the incident record above. Sister repo: [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix).

## 2026-12-06 ~00:14 PST — LM Studio, 15 files (script's first live run)

LM Studio showed the Rehydrated error again. This is the first live execution of this repo's `check-nul.ps1`: Arin ran it from `C:\AI-Workspace` (`pwsh -ExecutionPolicy Bypass -File C:/AI-Workspace/check-nul.ps1 -Rename`). **15 files were 100% NUL and renamed** with timestamp `20261206-001402`; 14 more were clean — the largest batch yet (previous: 12 files on 2026-12-03). All three conversation files were clean, so no chat data was lost; the 363 KB `gguf-metadata-cache.json` survived. The biggest single loss was `internal-engine-index.json` (718,011 bytes, 100% NUL). Full per-file table: [docs/measured-results.md](measured-results.md).

**Learned:** the script works exactly as designed on its first live run — and this time the per-file list was recorded in full, unlike the 2026-12-03 incident. The reopen after the renames is pending confirmation.

## Open items

- **The underlying PC crash / login hang is unexplained.** Renaming files recovers the app; it does not explain why the PC crashes during writes. If it recurs, investigate the crash (event logs, crash dumps), not just the files.
- **The reopen after the 2026-12-06 renames is pending confirmation.** The script itself is now verified live (first run 2026-12-06: 15 files renamed, 0 deleted — Issue #1 closed). Whether LM Studio recovered on reopen has not been reported yet.
- **The per-file list for the 2026-12-03 incident was not recorded** — only the total (12 files: 1 conversation file + 11 in `.internal\`). The 2026-12-06 incident's per-file list was recorded in full in [docs/measured-results.md](measured-results.md).
- **The watcher.node native crash** is a separate issue from the Rehydrated error and is not fixed by this repo.

---

[← Back to README](../README.md)
