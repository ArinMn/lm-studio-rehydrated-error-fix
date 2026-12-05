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

## Open items

- **The underlying PC crash / login hang is unexplained.** Renaming files recovers the app; it does not explain why the PC crashes during writes. If it recurs, investigate the crash (event logs, crash dumps), not just the files.
- **The adapted `check-nul.ps1` in this repo has not been executed yet.** It follows the sister repo's script pattern, which was verified live — but this LM Studio version was built on a machine with no PowerShell. Run it once on a Windows PC with a `.lmstudio` folder and record the output (Issue #1).
- **The per-file list for the 2026-12-03 incident was not recorded** — only the total (12 files: 1 conversation file + 11 in `.internal\`). If the incident recurs, record the file-by-file table the same way as the 2026-11-30 incident.
- **The watcher.node native crash** is a separate issue from the Rehydrated error and is not fixed by this repo.

---

[← Back to README](../README.md)
