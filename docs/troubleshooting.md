# 🛠️ Troubleshooting — Flight Rules

[← Back to README](../README.md)

If this happens, do that. Each entry states the symptom, then the fix.

---

## Setup summary

1. Close LM Studio and Bionic completely (no `LM Studio.exe` in Task Manager).
2. Run `.\check-nul.ps1` — read-only check, changes nothing.
3. Run `.\check-nul.ps1 -Rename` — renames only the corrupted files with a timestamped `.nul-corrupt-` suffix. Nothing is deleted.
4. Reopen LM Studio. It regenerates the renamed files fresh.

Full setup: [docs/install.md](install.md).

---

## The error is still there after renaming

- **Check again.** A new crash can zero-fill a new set of files. Re-run `.\check-nul.ps1` and rename anything newly flagged.
- **Check the other folders.** The script checks `.internal\`, `.internal\ui-state\`, and `conversations\`. If you checked by hand, make sure you named `.internal` explicitly — a scan that only checks `conversations/` misses `.internal/` entirely, because Python's `**` glob never descends into hidden folders.
- **Check for empty files.** An empty file also breaks `JSON.parse`. The script flags empty files as corrupt; a manual check that only counts NUL bytes in non-empty files misses them.
- **Check Bionic's folder too.** If you also run Bionic, its state lives in `.lmstudio\apps\bionic\.internal\` — this repo's script does not check that folder. Use the sister repo's script: [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix).
- **Make sure the apps were fully closed.** If LM Studio was still running during the check, it can rewrite a file mid-check. Close it fully and re-run.

## The check says a file is VALID but the app still fails

PowerShell `ConvertFrom-Json` **falsely reports NUL-filled files as VALID**. Never use it as the check. The only reliable check is counting NUL bytes:

```powershell
(Get-Content -Path <file> -AsByteStream | Where-Object { $_ -eq 0 }).Count
```

If the count is greater than 0, the file is corrupt — rename it, whatever `ConvertFrom-Json` says.

## The check found nothing but the error persists

- The corrupted file may live outside the three folders the script checks. The known state locations are `.lmstudio\.internal\`, `.lmstudio\.internal\ui-state\`, `.lmstudio\conversations\`, `.lmstudio\apps\bionic\.internal\`, and the workspace `window-1.json` at `.lmstudio\workspace\window-1.json`. Check each by its explicit path.
- The cause may not be NUL corruption this time. See "What was ruled out" below and the fix history — for example, a 2026-11-29 launch crash (`TypeError: Cannot read properties of null (reading 'get')`) was caused by `window-1.json` holding `"latestPath": "/developer/docs"`, not by NUL bytes, and was fixed by renaming `window-1.json`.

## The script says LM Studio is still running

Close LM Studio and Bionic, then check Task Manager for `LM Studio.exe`. Six `LM Studio.exe` processes can run (Bionic is a renderer inside LM Studio's Electron process, not a separate `bionic.exe`). End them all, then re-run the script.

## Pasted commands come out mangled

- Build paths with nested `Join-Path` — never a literal `\.` in a path, because `\.` loses its backslash when pasted from chat into PowerShell.
- Use only plain cmdlets, `$env:USERPROFILE`, and `.Count`. Do not use single-letter `$` variables or .NET type literals — they convert to mathematical Unicode characters on paste.
- Use PowerShell 7 syntax: `-AsByteStream` (not `-Encoding Byte`, which PowerShell 7 rejects).
- If PowerShell shows a red `>>` continuation prompt, it is waiting for a closing quote or bracket because the command was pasted as multiple lines — press Ctrl+C, then paste it as a single line.

## Failed approaches from the 2026-11-30 fix (for the record)

- **Bulk check with a `Select-Object` calculated property** — listed all files but the `NulCount` column came back blank for every file; the expression did not evaluate. Single-file commands worked.
- **Direct array comparison `(Get-Content ... -AsByteStream -eq 0).Count`** — PowerShell parsed `-eq` as a `Get-Content` parameter. Pipe to `Where-Object { $_ -eq 0 }` instead.
- **`foreach` loop with custom variables (`$file`, `$bytes`, `$nul`)** — copy-paste from chat mangled the `$` variables. The working commands avoid custom variables entirely.

## What was ruled out (not the cause)

These were all checked during the 2026-11-28 session and are **not** the cause of the Rehydrated error. Full detail is in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix):

| Suspect | Check | Result |
|---|---|---|
| VC++ runtime | Reinstalled (`winget install --id Microsoft.VCRedist.2015+.x64 --force`) + restart | No fix — ruled out |
| Serena MCP | Disabled (`enabled=false`), full close and reopen | No fix — ruled out |
| All MCP servers | All 17 disabled | No fix — ruled out |
| `window-1.json` / `global.json` | Validated as JSON (2026-11-28) | Both valid — ruled out |
| `projects-registry.json` | Validated (1,040 bytes, identical to its `.bak`) | Valid — ruled out |
| SQLite databases | `project.sqlite` and `ng-sessions.sqlite`, read-only | Integrity `ok`, 0 invalid session/draft JSON — ruled out |
| Disk health | All 7 disks checked | Healthy (I/O errors only on a USB probe stick) — ruled out |
| LM Studio version | 0.4.28+2 → 0.4.29, Bionic 1.2.2 → 1.2.3 | No fix — ruled out |
| LM Studio running vs closed | Bionic tried both ways | Failed either way — ruled out |

## Do not conflate: the watcher.node crash

The watcher.node native crash is a **different** issue. WinDbg analysis of the crash dumps points to `watcher.node` at offset `0x18ec7`, C++ exception `e06d7363`, type `Napi::Error`, symbol `watcher+18ec7`, stack `KERNELBASE!RaiseException → watcher+0x18ec7 → Bionic!napi_create_double → watcher+0x6b54`. It is a downstream symptom of Bionic repeatedly failing to load the same conversation data at startup — not the root cause of the Rehydrated error, and not fixed by renaming NUL files. Keep the two issues separate.

## The PC crash itself keeps happening

Renaming files fixes the startup error; it does not fix the crash that zero-filled them. If the PC crash or login hang recurs, investigate the crash itself — event logs, crash dumps in `%LOCALAPPDATA%\CrashDumps` — not just the files. The underlying crash is itself unexplained.

---

[← Back to README](../README.md)
