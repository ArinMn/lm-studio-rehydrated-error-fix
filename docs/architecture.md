# 🏗️ Architecture

[← Back to README](../README.md)

How the Rehydrated error happens, how the fix works, and the rules that keep the fix safe.

---

## The system

LM Studio is an Electron app. At startup, it **rehydrates** its saved state: it reads JSON files from disk — window layout, project registry, model indexes, backend preferences, conversations — and parses them with `JSON.parse` to rebuild the session.

Bionic runs as a child window (renderer) inside the same LM Studio Electron process — there is no separate `bionic.exe` — which is why the same corruption hits Bionic and why the dialog says "Failed to Start LM Studio" even when you opened Bionic. The Bionic side is documented in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

## Failure mode

A PC crash, black screen, or login hang while the app is writing a state file zero-fills it: every byte becomes NUL (`0x00`). The next startup reads a file that starts with a NUL byte, `JSON.parse` fails at line 1, column 1, and the app shows the Rehydrated error dialog and stops. The error is **not** written to `main.log`, because it happens in the renderer process, not the main process.

![How the error happens](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/how-it-happens.svg)

1. **PC Crashes** — During a Write
2. **JSON Zero-Filled** — 100% NUL Bytes
3. **LM Studio Rehydrates** — State at Startup
4. **JSON.parse Fails** — Line 1, Column 1
5. **Rehydrated Error** — Dialog on Start
6. **LM Studio Won't Start** — No Way Past It

## The fix algorithm

![The fix](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/the-fix.svg)

1. **Close LM Studio** — And Bionic Too
2. **Byte-Check .internal** — Name Paths Explicitly
3. **Flag Any NUL Byte** — And Empty Files
4. **Rename Only** — Corrupted Files
5. **Never Delete** — .nul-corrupt- Suffix
6. **Reopen LM Studio** — Files Regenerate
7. **Back to Work** — No Data Lost

The fix works in a fixed order: **close** first, then **check**, then **rename only what is corrupt**, then **reopen**. Never rename before checking, and never delete.

## Detection rule — why byte counting, not JSON validation

PowerShell `ConvertFrom-Json` **falsely reports NUL-filled files as VALID**. A JSON-validity check is a false positive and must never be the only check. The reliable check is counting NUL (zero) bytes with `Get-Content -AsByteStream` piped to `Where-Object { $_ -eq 0 }`, then `.Count`. Only the byte count exposes the corruption.

A file is corrupt when it is **empty** or when it contains **any** NUL byte. The threshold is not 100% NUL: a file that is half NUL is still unparseable, and an empty file breaks `JSON.parse` the same way a NUL-filled one does.

## Detection rule — why `.internal` must be named explicitly

Python's `**` glob never descends into hidden folders, so a scan that only checks `conversations/` never sees `.internal/` — and `.internal/` is where most of the corrupted files live (11 of the 12 files in the 2026-12-03 incident). The first scan in that incident found only 1 corrupted conversation file; the corrected scan, naming `.internal` explicitly, found the other 11. Every check must name the `.internal` paths explicitly: `.lmstudio\.internal\` and `.lmstudio\.internal\ui-state\`.

## Safety rules

- **Rename, never delete.** The timestamped `.nul-corrupt-` suffix preserves the corrupted file for evidence and lets the app regenerate a fresh one. Deleting destroys the only record of what the crash did.
- **Rename only confirmed corrupt files.** A clean file (0 NUL bytes, non-empty) is left untouched. Guessing costs data.
- **Close the apps first.** A running process can hold a lock or rewrite a file mid-check, which makes the byte count meaningless. Close Bionic too — it shares the `.lmstudio` folder.
- **Check every folder.** Conversations can be casualties too — `1793522409400.conversation.json` was emptied in an earlier crash — so check `conversations/` as well as `.internal/`.
- **Do not trust one check.** A file that passes `ConvertFrom-Json` can still be 100% NUL. Byte count is the check that decides.
- **Investigate a recurring crash.** If the PC crash or login hang itself recurs, investigate the crash (event logs, crash dumps), not just the files. The underlying crash is itself unexplained, and renaming files does not fix it.

## What the fix does not do

- It does not repair a corrupted file. The file is unrecoverable — every byte is zero — so the app regenerates it fresh.
- It does not restore window layout or open tabs. Those reset when `window-1.json` is regenerated.
- It does not fix the watcher.node native crash. That is a different issue (WinDbg: C++ exception `e06d7363`, type `Napi::Error`, symbol `watcher+18ec7`) and must not be conflated with the Rehydrated error.
- It does not prevent the next crash from zero-filling files again. It only makes recovery fast and safe.

---

[← Back to README](../README.md)
