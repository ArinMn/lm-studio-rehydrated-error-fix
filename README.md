# 🚨 Fix the LM Studio Rehydrated Error

**LM Studio won't start with a Rehydrated error? Corrupted JSON files are the cause — find them and fix them without deleting anything.**

[![PowerShell 7](https://img.shields.io/badge/PowerShell-7-blue?style=flat-square&logo=powershell)](https://learn.microsoft.com/powershell/)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-blue?style=flat-square&logo=windows)](https://www.microsoft.com/windows)
[![LM Studio](https://img.shields.io/badge/LM_Studio-orange?style=flat-square)](https://lmstudio.ai/)
[![Bionic](https://img.shields.io/badge/Bionic-blue?style=flat-square)](https://github.com/ArinMn/bionic-rehydrated-error-fix)
[![Fix v1.0](https://img.shields.io/badge/Fix-v1.0-brightgreen?style=flat-square)]()
[![License](https://img.shields.io/badge/License-Apache_2.0-blue?style=flat-square)](LICENSE)

> **Flight rules for a startup failure.** This page is a runbook, not a product tour: the fix comes first, the proof second, the why last. If LM Studio is showing the error right now, start at [Fix it now](#fix-it-now) and read nothing else first.

## At a glance

| | |
|---|---|
| **Applies to** | LM Studio on Windows 10 or 11 — reference PC: Windows 11, LM Studio 0.4.30 |
| **Symptom** | `Failed to Start LM Studio — Rehydrated error: SyntaxError: JSON.parse: unexpected character at line 1 column 1 of the JSON data` |
| **Cause** | State JSON files zero-filled to 100% NUL bytes by a PC crash during a write |
| **Fix** | Byte-check, rename only the corrupted files, reopen — nothing is deleted |
| **Verified** | Three live LM Studio incidents: 2026-11-30 (4 files), 2026-12-03 (12 files), and 2026-12-06 (15 files) |
| **Script** | `check-nul.ps1` — **verified live 2026-12-06**: first run renamed 15 files, 0 deleted (Issue #1, closed) |

---

## Symptom

At startup, LM Studio shows a dialog:

```text
Failed to Start LM Studio — Rehydrated error: SyntaxError: JSON.parse: unexpected character at line 1 column 1 of the JSON data
```

"Rehydrated" means the app is reloading its saved state (window layout, project registry, model indexes, conversations) from JSON files on disk. `JSON.parse` fails at line 1, column 1, which means the file does not even start with valid JSON — it starts with a NUL byte.

## Impact

The app will not start at all. There is no partial load, no fallback, and no way past the dialog. The error is **not** written to `main.log` — that log only shows a hardware survey and a clean exit — because the failure happens in the renderer (UI) process, not the main process. Do not keep re-reading `main.log` once those two lines are seen; it is exhausted as evidence.

---

## Fix it now

![The fix](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/the-fix.svg)

1. **Close LM Studio — and Bionic too.** Check Task Manager: no `LM Studio.exe` process may be running. A running process can hold a lock or rewrite a file mid-check. Bionic runs inside LM Studio's Electron process, so closing LM Studio closes both.
2. **Byte-check `.internal` — name the paths explicitly.** Run the check (read-only, changes nothing):

```powershell
.\check-nul.ps1
```

3. **Flag any NUL byte — and empty files.** A file is corrupt when it is empty (an empty file also breaks `JSON.parse`) or when it contains **any** NUL byte — not just 100% NUL. A file is clean only when it has zero NUL bytes.
4. **Rename only the corrupted files:**

```powershell
.\check-nul.ps1 -Rename
```

5. **Never delete.** Each corrupted file is renamed with a timestamped `.nul-corrupt-` suffix, for example `window-1.json.nul-corrupt-20261130-012233`. The corrupted file stays on disk as evidence.
6. **Reopen LM Studio.** It regenerates the renamed files fresh and the Rehydrated error is gone.
7. **Back to work — no data lost.** No chat history, models, or settings are lost — those live elsewhere. Only window layout and open tabs reset.

**Verify:** LM Studio opens and the Rehydrated error is gone. **Roll back:** nothing was deleted, so a rename can be undone by renaming the file back to its original name.

> **First live run: 2026-12-06 ~00:14 PST.** This repo's `check-nul.ps1` ran for the first time on the reference PC (`pwsh -ExecutionPolicy Bypass -File C:/AI-Workspace/check-nul.ps1 -Rename`) and renamed 15 corrupted files, 0 deleted — the largest batch yet. All three conversation files were clean. LM Studio reopened clean after the renames — confirmed by Arin 2026-12-06. Full numbers: [docs/measured-results.md](docs/measured-results.md).

**Check first, rename only what is broken, reopen.**

---

## Diagnose — prove it before you rename

Count NUL bytes in one file:

```powershell
(Get-Content -Path (Join-Path (Join-Path (Join-Path $env:USERPROFILE ".lmstudio") ".internal") "model-index-cache.json") -AsByteStream | Where-Object { $_ -eq 0 }).Count
```

If the count is greater than 0, the file is corrupt — rename it.

> **The key finding: name `.internal` explicitly.** Python's `**` glob never descends into hidden folders, so a scan that only checks `conversations/` never sees `.internal/` — and `.internal/` is where most of the corrupted files live. In the 2026-12-03 incident, the first scan found only 1 corrupted conversation file; the corrected scan, naming `.internal` explicitly, found 11 more. Name the `.internal` paths explicitly in every check: `.lmstudio\.internal\`, `.lmstudio\.internal\ui-state\`, and `.lmstudio\conversations\`.

And never trust a single validity check: PowerShell `ConvertFrom-Json` **falsely reports NUL-filled files as VALID**. Only byte-level NUL counting exposes the corruption.

---

## Why it happens

A PC crash, black screen, or login hang while the app is writing state files zero-fills them: every byte becomes NUL (`0x00`). A file that was valid JSON becomes 100% NUL bytes. An empty file breaks `JSON.parse` the same way. This is a zero-write corruption, not an encoding issue, and there is no good backup to restore — the `.bak` files can be zero-filled too.

![How the error happens](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/how-it-happens.svg)

1. **PC Crashes** — During a Write
2. **JSON Zero-Filled** — 100% NUL Bytes
3. **LM Studio Rehydrates** — State at Startup
4. **JSON.parse Fails** — Line 1, Column 1
5. **Rehydrated Error** — Dialog on Start
6. **LM Studio Won't Start** — No Way Past It

> **One thing to know:** the crash causes the corruption, not any tool you ran. The black screens in the 2026-11-30 incident came from pushing the Qwen3.8-27B load settings too far (GPU offload / KV cache tuning) — but the crash is what zero-filled the files. If the PC crash or login hang itself recurs, investigate the crash (event logs, crash dumps), not just the files. The underlying crash is itself unexplained.

---

## Incident log

Three LM Studio incidents, all fixed the same way — rename only, never delete:

| Incident | Corrupted files | Where | Outcome |
|---|---|---|---|
| 2026-11-30 ~01:15–01:22 PST | 4 files, 100% NUL (2 more clean) | `C:\Users\Arin-Mn\.lmstudio\.internal\` | Renamed, LM Studio recovered |
| 2026-12-03 23:55 – 2026-12-04 00:14 PST | 12 files total: 1 conversation file + 11 in `.internal\` | `.lmstudio\conversations\` and `.lmstudio\.internal\` | Renamed, LM Studio recovered |
| 2026-12-06 ~00:14 PST | 15 files, 100% NUL (14 more clean) | `.lmstudio\.internal\` and `.lmstudio\.internal\ui-state\` | Renamed; LM Studio reopened clean, confirmed 2026-12-06 |

A conversation file can be a casualty too: `1793522409400.conversation.json` was emptied and corrupted in an earlier crash and still needed fixing. Check `conversations/` as well as `.internal/` — but name both paths explicitly.

In the 2026-12-06 incident all three conversation files were clean — no chat data lost — and the 363 KB `gguf-metadata-cache.json` survived too; the biggest single loss was `internal-engine-index.json` (718,011 bytes, 100% NUL).

The sister incident — Bionic, 2026-11-28, 4 files in `apps\bionic\.internal\` — is documented in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

Full numbers and the file-by-file tables: [docs/measured-results.md](docs/measured-results.md).

---

## Example output

Real run from the 2026-11-30 incident (trimmed):

| File | Size (bytes) | NUL bytes | Status |
|---|---|---|---|
| `.lmstudio\.internal\backend-preferences-v2.json` | 282 | 0 | Clean — left untouched |
| `.lmstudio\.internal\internal-engine-index.json` | 572,842 | 572,842 | **100% NUL — renamed** |
| `.lmstudio\.internal\model-index-cache.json` | 465,904 | 465,904 | **100% NUL — renamed** |
| `.lmstudio\.internal\projects-registry.json` | 219 | 219 | **100% NUL — renamed** |
| `.lmstudio\.internal\download-jobs-info.json` | 16 | 0 | Clean — left untouched |
| `.lmstudio\.internal\ui-state\window-1.json` | 4,727 | 4,727 | **100% NUL — renamed** |

**If a file has any NUL bytes at all, or is empty, rename it — do not load the app on top of it.**

Full output: [docs/example-output.md](docs/example-output.md).

---

## What was ruled out

These were all checked during the 2026-11-28 session and are **not** the cause of the Rehydrated error: the VC++ runtime (reinstalled, no fix), Serena and all MCP servers (disabled, no fix), the current `window-1.json` and `global.json` (both valid JSON), `projects-registry.json` (valid, 1,040 bytes, when checked on 2026-11-28), the SQLite databases (integrity `ok`, 0 invalid session or draft JSON), and disk health (all disks Healthy). The watcher.node native crash (WinDbg: C++ exception `e06d7363`, type `Napi::Error`, symbol `watcher+18ec7`) is a **different** issue — do not conflate it with the Rehydrated error. Full detail: [docs/troubleshooting.md](docs/troubleshooting.md) and the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

Upstream issue [lmstudio-ai/lmstudio-bug-tracker #2664](https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues/2664), filed by ArinMn, is **closed**.

---

## Works with

This repo fixes the Rehydrated error in **LM Studio**. Its sister repo, [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix), fixes the same error in **Bionic**. Same manufacturer — LM Studio makes Bionic — same shared `.lmstudio` folder, same root cause, same fix pattern; only the paths differ. Bionic's corrupted files live in `.lmstudio\apps\bionic\.internal\`; LM Studio's live in `.lmstudio\.internal\`.

| Host | Status |
|---|---|
| **LM Studio** | ✅ Tested — fix verified live in the 2026-11-30 incident (4 files in `.internal\` renamed, LM Studio recovered), the 2026-12-03 incident (12 files renamed, LM Studio recovered), and the 2026-12-06 incident (15 files renamed by this repo's `check-nul.ps1` on its first live run; LM Studio reopened clean, confirmed 2026-12-06) |
| **Bionic** | See the sister repo: [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix) — the same fix verified there in the 2026-11-28 incident (4 files in `apps\bionic\.internal\` renamed). This repo's script checks LM Studio paths only; Bionic paths are the sister repo's scope. |

LM Studio is the host verified in this repo, in three real incidents on the reference PC — not in a lab.

---

## Docs

| Page | What it covers |
|---|---|
| [docs/install.md](docs/install.md) | Runbook procedure: before you start, the three steps, manual commands, copy-paste rules |
| [docs/architecture.md](docs/architecture.md) | How the error happens, the fix algorithm, the rules that keep the fix safe |
| [docs/example-output.md](docs/example-output.md) | The full real check output from the 2026-11-30 incident |
| [docs/measured-results.md](docs/measured-results.md) | File-by-file numbers from all three LM Studio incidents |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Flight rules: if this happens, do that — plus what was ruled out |
| [docs/fix-history.md](docs/fix-history.md) | Incident history — what broke, what changed, why |
| [docs/posting.md](docs/posting.md) | Repo layout, pre-push checklist, suggested description and topics |

---

## Security note

During troubleshooting, `ng-mcp.json` / `mcp.json` were pasted into a chat session, and those files contained live GitHub and Meta API credentials. If you ever paste a config file anywhere, check it for credentials first — and rotate any credential that was exposed. No credential values are reproduced anywhere in this repo. See [SECURITY.md](SECURITY.md).

---

*Fix v1.0 · 2026-12-05 · Built for the reference PC (Windows 11, LM Studio 0.4.30) · **Check first, rename only what is broken, reopen.***
