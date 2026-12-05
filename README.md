# 🔧 Fix the LM Studio Rehydrated Error

**LM Studio won't start with a Rehydrated error? Corrupted JSON files are the cause — find them and fix them without deleting anything.**

[![PowerShell 7](https://img.shields.io/badge/PowerShell-7-blue?style=flat-square&logo=powershell)](https://learn.microsoft.com/powershell/)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-blue?style=flat-square&logo=windows)](https://www.microsoft.com/windows)
[![LM Studio](https://img.shields.io/badge/LM_Studio-orange?style=flat-square)](https://lmstudio.ai/)
[![Bionic](https://img.shields.io/badge/Bionic-blue?style=flat-square)](https://github.com/ArinMn/bionic-rehydrated-error-fix)
[![Fix v1.0](https://img.shields.io/badge/Fix-v1.0-brightgreen?style=flat-square)]()
[![License](https://img.shields.io/badge/License-Apache_2.0-blue?style=flat-square)](LICENSE)

---

## Works with

This repo fixes the Rehydrated error in **LM Studio**. Its sister repo, [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix), fixes the same error in **Bionic**. Same manufacturer — LM Studio makes Bionic — same shared `.lmstudio` folder, same root cause, same fix pattern; only the paths differ. Bionic's corrupted files live in `.lmstudio\apps\bionic\.internal\`; LM Studio's live in `.lmstudio\.internal\`.

| Host | Status |
|---|---|
| **LM Studio** | ✅ Tested — fix verified live in the 2026-11-30 incident (4 files in `.internal\` renamed, LM Studio recovered) and the 2026-12-03 incident (12 files renamed, LM Studio recovered) |
| **Bionic** | See the sister repo: [bionic-rehydrated-error-fix](https://github.com/ArinMn/bionic-rehydrated-error-fix) — the same fix verified there in the 2026-11-28 incident (4 files in `apps\bionic\.internal\` renamed). This repo's script checks LM Studio paths only; Bionic paths are the sister repo's scope. |

LM Studio is the host verified in this repo, in two real incidents on the reference PC — not in a lab.

## What the error is

At startup, LM Studio shows a dialog:

```text
Failed to Start LM Studio — Rehydrated error: SyntaxError: JSON.parse: unexpected character at line 1 column 1 of the JSON data
```

"Rehydrated" means the app is reloading its saved state (window layout, project registry, model indexes, conversations) from JSON files on disk. `JSON.parse` fails at line 1, column 1, which means the file does not even start with valid JSON — it starts with a NUL byte.

## What it does

The app will not start at all. There is no partial load, no fallback, and no way past the dialog. The error is **not** written to `main.log` — that log only shows a hardware survey and a clean exit — because the failure happens in the renderer (UI) process, not the main process. Do not keep re-reading `main.log` once those two lines are seen; it is exhausted as evidence.

## What causes it

A PC crash, black screen, or login hang while the app is writing state files zero-fills them: every byte becomes NUL (`0x00`). A file that was valid JSON becomes 100% NUL bytes. An empty file breaks `JSON.parse` the same way. This is a zero-write corruption, not an encoding issue, and there is no good backup to restore — the `.bak` files can be zero-filled too.

> **One thing to know:** the crash causes the corruption, not any tool you ran. The black screens in the 2026-11-30 incident came from pushing the Qwen3.8-27B load settings too far (GPU offload / KV cache tuning) — but the crash is what zero-filled the files. If the PC crash or login hang itself recurs, investigate the crash (event logs, crash dumps), not just the files. The underlying crash is itself unexplained.

![How the error happens](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/how-it-happens.svg)

1. **PC Crashes** — During a Write
2. **JSON Zero-Filled** — 100% NUL Bytes
3. **LM Studio Rehydrates** — State at Startup
4. **JSON.parse Fails** — Line 1, Column 1
5. **Rehydrated Error** — Dialog on Start
6. **LM Studio Won't Start** — No Way Past It

---

## How to fix it

Close LM Studio fully (and Bionic too, since they share the `.lmstudio` folder), byte-check the state JSONs, rename **only** the corrupted files with a timestamped `.nul-corrupt-` suffix, never delete anything, and reopen. LM Studio regenerates the renamed files fresh. No chat history, models, or settings are lost — those live elsewhere. Only window layout and open tabs reset.

![The fix](https://raw.githubusercontent.com/ArinMn/lm-studio-rehydrated-error-fix/main/docs/images/the-fix.svg)

1. **Close LM Studio** — And Bionic Too
2. **Byte-Check .internal** — Name Paths Explicitly
3. **Flag Any NUL Byte** — And Empty Files
4. **Rename Only** — Corrupted Files
5. **Never Delete** — .nul-corrupt- Suffix
6. **Reopen LM Studio** — Files Regenerate
7. **Back to Work** — No Data Lost

**Check first, rename only what is broken, reopen.**

---

## The key finding: name `.internal` explicitly

Python's `**` glob never descends into hidden folders, so a scan that only checks `conversations/` never sees `.internal/` — and `.internal/` is where most of the corrupted files live. In the 2026-12-03 incident, the first scan found only 1 corrupted conversation file; the corrected scan, naming `.internal` explicitly, found 11 more. Name the `.internal` paths explicitly in every check. Also flag **empty** files (an empty file also breaks `JSON.parse`) and **any** file with **any** NUL byte, not just 100% NUL.

And never trust a single validity check: PowerShell `ConvertFrom-Json` **falsely reports NUL-filled files as VALID**. Only byte-level NUL counting exposes the corruption.

---

## Results at a glance

Two LM Studio incidents, both fixed the same way — rename only, never delete:

| Incident | Corrupted files | Where | Outcome |
|---|---|---|---|
| 2026-11-30 ~01:15–01:22 PST | 4 files, 100% NUL (2 more clean) | `C:\Users\Arin-Mn\.lmstudio\.internal\` | Renamed, LM Studio recovered |
| 2026-12-03 23:55 – 2026-12-04 00:14 PST | 12 files total: 1 conversation file + 11 in `.internal\` | `.lmstudio\conversations\` and `.lmstudio\.internal\` | Renamed, LM Studio recovered |

A conversation file can be a casualty too: `1793522409400.conversation.json` was emptied and corrupted in an earlier crash and still needed fixing. Check `conversations/` as well as `.internal/` — but name both paths explicitly.

The sister incident — Bionic, 2026-11-28, 4 files in `apps\bionic\.internal\` — is documented in the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

Full numbers and the file-by-file tables: [docs/measured-results.md](docs/measured-results.md).

---

## Quick start

1. **Close LM Studio and Bionic completely.** Check Task Manager — no `LM Studio.exe` process may be running. A running process can hold a lock or rewrite a file mid-check. Bionic runs inside LM Studio's Electron process, so closing LM Studio closes both.
2. **Open PowerShell 7** and download this repo, or copy `check-nul.ps1` to your PC.
3. **Check for corruption** (read-only — changes nothing):

```powershell
.\check-nul.ps1
```

4. **Rename only the corrupted files** (adds a timestamped `.nul-corrupt-` suffix, deletes nothing):

```powershell
.\check-nul.ps1 -Rename
```

5. **Reopen LM Studio.** It regenerates the renamed files fresh and the Rehydrated error is gone.

Full setup, the manual one-file-at-a-time commands, and the copy-paste rules that keep PowerShell commands intact: [docs/install.md](docs/install.md).

> **Note:** the `check-nul.ps1` in this repo was adapted from the sister repo's script, which was verified live in the 2026-11-28 and 2026-11-30 incidents. The adapted LM Studio version has **not** been executed yet — there is no PowerShell on the machine that built this repo. Run `.\check-nul.ps1` once on a Windows PC with a `.lmstudio` folder and record the output before announcing the repo (tracked in Issue #1).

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

---

## What was ruled out

These were all checked during the 2026-11-28 session and are **not** the cause of the Rehydrated error: the VC++ runtime (reinstalled, no fix), Serena and all MCP servers (disabled, no fix), the current `window-1.json` and `global.json` (both valid JSON), `projects-registry.json` (valid, 1,040 bytes, when checked on 2026-11-28), the SQLite databases (integrity `ok`, 0 invalid session or draft JSON), and disk health (all disks Healthy). The watcher.node native crash (WinDbg: C++ exception `e06d7363`, type `Napi::Error`, symbol `watcher+18ec7`) is a **different** issue — do not conflate it with the Rehydrated error. Full detail: [docs/troubleshooting.md](docs/troubleshooting.md) and the [sister repo](https://github.com/ArinMn/bionic-rehydrated-error-fix).

Upstream issue [lmstudio-ai/lmstudio-bug-tracker #2664](https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues/2664), filed by ArinMn, is **closed**.

---

## Docs

| Page | What it covers |
|---|---|
| [docs/install.md](docs/install.md) | Full setup, the check script, manual commands, restart rules, copy-paste rules |
| [docs/architecture.md](docs/architecture.md) | How the error happens, the fix algorithm, the rules that keep the fix safe |
| [docs/example-output.md](docs/example-output.md) | The full real check output from the 2026-11-30 incident |
| [docs/measured-results.md](docs/measured-results.md) | File-by-file numbers from both LM Studio incidents |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Every common failure and its exact fix, plus what was ruled out |
| [docs/fix-history.md](docs/fix-history.md) | Incident history — what broke, what changed, why |
| [docs/posting.md](docs/posting.md) | Repo layout, pre-push checklist, suggested description and topics |

---

## Security note

During troubleshooting, `ng-mcp.json` / `mcp.json` were pasted into a chat session, and those files contained live GitHub and Meta API credentials. If you ever paste a config file anywhere, check it for credentials first — and rotate any credential that was exposed. No credential values are reproduced anywhere in this repo. See [SECURITY.md](SECURITY.md).

---

*Fix v1.0 · 2026-12-05 · Built for the reference PC (Windows 11, LM Studio 0.4.30) · **Check first, rename only what is broken, reopen.***
