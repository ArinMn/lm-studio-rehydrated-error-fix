# 🚀 Posting — Maintainer Checklist

[← Back to README](../README.md)

Repo layout and pre-push checklist for this project.

---

## Repo layout

```text
lm-studio-rehydrated-error-fix/
├── README.md               ← this repo's front page (runbook: fix first, proof second)
├── check-nul.ps1           ← the fix: byte-check + rename-only, never deletes
├── LICENSE                 ← Apache 2.0, Copyright 2026 Arin Menasakanian
├── SECURITY.md             ← supported versions, private vulnerability reporting
├── social-preview.png      ← 1280×640 banner
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug_report.md
│   │   └── feature_request.md
│   └── dependabot.yml      ← weekly version updates
├── .devcontainer/
│   └── devcontainer.json   ← Codespaces prebuilds
└── docs/
    ├── install.md          ← runbook procedure, manual commands, copy-paste rules
    ├── architecture.md     ← how the error happens, the fix algorithm, safety rules
    ├── example-output.md   ← the full real check output (2026-11-30)
    ├── measured-results.md ← file-by-file numbers from both LM Studio incidents
    ├── troubleshooting.md  ← flight rules: if this happens, do that
    ├── fix-history.md      ← incident history — what broke, what changed, why
    ├── posting.md          ← this page
    └── images/
        ├── how-it-happens.svg  ← runbook-rail diagram: how the error happens (6 steps)
        └── the-fix.svg         ← runbook-rail diagram: the fix (7 steps)
```

GitHub renders the tables and callouts in these files natively. The runbook-rail diagrams are standalone SVG files under `docs/images/`, linked from the README and `docs/architecture.md`.

---

## Checklist before pushing

1. Verify every file is non-empty and has the correct content — run the check script's logic against the incident tables before announcing the repo.
2. Keep the README short — the detail lives in `docs/`, linked from the README. Do not paste the full incident tables back into the README.
3. **Never commit a full `mcp.json`, a token, or any other credential.** A full working `mcp.json` contains other servers and, in at least one case on the reference PC, an authorization token in a header. During troubleshooting, `ng-mcp.json` / `mcp.json` were pasted into a chat session and contained live GitHub and Meta API credentials — those credentials should be rotated, and no credential value is reproduced anywhere in this repo.
4. Replace the example user path (`Arin-Mn`) in the docs with your own Windows user folder if you are not the reference user — or keep it as the worked example and add your own path alongside.
5. **Run the check script once from the repo copy before announcing:** `.\check-nul.ps1` on a Windows machine with a `.lmstudio` folder. If it prints a clean/corrupt table, the repo copy is good. This has not been done yet for this adapted LM Studio version — it was built on a machine with no PowerShell (tracked in Issue #1). Do not claim the script was run until it has been.
6. US spelling throughout (maximizes, not maximises). Check the whole repo, not just the README.
7. Only the host actually tested live gets a ✅ in the Works with table. Bionic is covered by the sister repo, not this one — link to it, do not claim it here.

Suggested repo description:

```text
LM Studio won't start with a Rehydrated error? Corrupted JSON files are the cause — find them and fix them without deleting anything.
```

Suggested topics: `lm-studio`, `troubleshooting`, `json`, `windows`, `error-fix`, `powershell`

---

## Limitations

- **Tested on one machine.** The fix was verified live in two LM Studio incidents on the reference PC (Windows 11, LM Studio 0.4.30). The procedure is the same on any Windows LM Studio install, but only that machine is verified end to end.
- **Windows + PowerShell 7 first.** Paths and the `-AsByteStream` check come from a Windows PowerShell 7 setup. The corruption pattern (zero-filled JSON) is not Windows-specific in principle, but the script and commands are.
- **The fix recovers the app; it does not fix the crash.** If the PC crash or login hang recurs, investigate the crash itself (event logs, crash dumps). The underlying crash is itself unexplained.
- **The watcher.node native crash is a different issue** and is not fixed by this repo.
- **The per-file list for the 2026-12-03 incident was not recorded** — only the total (12 files: 1 conversation file + 11 in `.internal\`).

---

[← Back to README](../README.md)
