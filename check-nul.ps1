<#
.SYNOPSIS
    Check LM Studio JSON state files for NUL-byte corruption and,
    with -Rename, rename only the corrupted files. Never deletes anything.

.DESCRIPTION
    After a PC crash, black screen, or login hang, LM Studio state files
    can be zero-filled: every byte becomes NUL (0x00). The app then fails
    at startup with:
        Failed to Start LM Studio — Rehydrated error: SyntaxError:
        JSON.parse: unexpected character at line 1 column 1 of the JSON data

    PowerShell ConvertFrom-Json FALSELY reports NUL-filled files as VALID,
    so this script counts NUL bytes directly — the only reliable check.

    KEY POINT: hidden folders are named explicitly. A glob that only checks
    conversations/ never sees .internal/, where most corrupted files live.
    In the 2026-12-03 incident the first scan found only 1 conversation
    file; the corrected scan, naming .internal explicitly, found 11 more.
    This script checks .internal/, .internal/ui-state/ and conversations/
    by their full paths.

    Flags a file as CORRUPT when it is EMPTY (an empty file also breaks
    JSON.parse) or when it contains ANY NUL byte — not just 100% NUL.

    With -Rename, each corrupt file is renamed with a timestamped
    .nul-corrupt- suffix, e.g.:
        window-1.json.nul-corrupt-20261130-012233
    The corrupted file is preserved for evidence and the app regenerates
    a fresh one on reopen. Nothing is ever deleted.

    Close Bionic too before running this script — Bionic shares the
    .lmstudio folder with LM Studio. Bionic's own state files live in
    apps/bionic/.internal/ and are covered by the sister repo
    (https://github.com/ArinMn/bionic-rehydrated-error-fix).

    FIRST LIVE RUN: 2026-12-06 ~00:14 PST. This script ran for the first
    time on the reference PC (script saved to C:\AI-Workspace) and
    renamed 15 corrupted files with timestamp 20261206-001402, 0 deleted.
    All 15 were 100% NUL; all 3 conversation files were clean. The
    reopen after the renames is pending confirmation — see Issue #1
    (closed with the recorded output) and docs/measured-results.md,
    Incident 4.

.PARAMETER LmStudioRoot
    The .lmstudio folder. Default: $env:USERPROFILE\.lmstudio

.PARAMETER Rename
    Rename the corrupted files instead of only reporting them.

.EXAMPLE
    .\check-nul.ps1
    Read-only check. Changes nothing.

.EXAMPLE
    .\check-nul.ps1 -Rename
    Rename only the corrupted files, then reopen LM Studio.
#>
[CmdletBinding()]
param(
    [string]$LmStudioRoot = (Join-Path $env:USERPROFILE ".lmstudio"),
    [switch]$Rename
)

$running = Get-Process -Name "LM Studio" -ErrorAction SilentlyContinue
if ($running) {
    Write-Warning "LM Studio is still running. Close LM Studio and Bionic completely before checking — a running process can hold a lock or rewrite a file mid-check."
    return
}

if (-not (Test-Path -LiteralPath $LmStudioRoot)) {
    Write-Error "Folder not found: $LmStudioRoot"
    return
}

# Hidden folders are named explicitly — never rely on a recursive glob
# to find them. Each entry below is one folder that holds state JSON.
$checkFolders = @(
    (Join-Path $LmStudioRoot ".internal"),
    (Join-Path (Join-Path $LmStudioRoot ".internal") "ui-state"),
    (Join-Path $LmStudioRoot "conversations")
)

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$corruptCount = 0
$cleanCount = 0

foreach ($folder in $checkFolders) {
    if (-not (Test-Path -LiteralPath $folder)) {
        Write-Host "SKIP (missing): $folder"
        continue
    }
    $files = Get-ChildItem -LiteralPath $folder -File -Filter "*.json" -ErrorAction SilentlyContinue
    foreach ($file in $files) {
        if ($file.Length -eq 0) {
            Write-Host ("EMPTY    {0} bytes={1}" -f $file.FullName, $file.Length)
            $corruptCount++
            if ($Rename) {
                Rename-Item -LiteralPath $file.FullName -NewName ($file.Name + ".nul-corrupt-" + $stamp)
                Write-Host ("  renamed -> {0}.nul-corrupt-{1}" -f $file.Name, $stamp)
            }
            continue
        }
        $nulCount = (Get-Content -LiteralPath $file.FullName -AsByteStream | Where-Object { $_ -eq 0 }).Count
        if ($nulCount -gt 0) {
            Write-Host ("CORRUPT  {0} bytes={1} nul={2}" -f $file.FullName, $file.Length, $nulCount)
            $corruptCount++
            if ($Rename) {
                Rename-Item -LiteralPath $file.FullName -NewName ($file.Name + ".nul-corrupt-" + $stamp)
                Write-Host ("  renamed -> {0}.nul-corrupt-{1}" -f $file.Name, $stamp)
            }
        }
        else {
            Write-Host ("CLEAN    {0} bytes={1}" -f $file.FullName, $file.Length)
            $cleanCount++
        }
    }
}

Write-Host ""
if ($corruptCount -eq 0) {
    Write-Host ("No corrupt files found. Clean: {0}." -f $cleanCount)
}
elseif ($Rename) {
    Write-Host ("Renamed {0} corrupt file(s). Clean: {1}. Reopen LM Studio — it regenerates the renamed files fresh." -f $corruptCount, $cleanCount)
}
else {
    Write-Host ("Found {0} corrupt file(s). Clean: {1}. Re-run with -Rename to rename only the corrupt files (nothing is deleted)." -f $corruptCount, $cleanCount)
}
