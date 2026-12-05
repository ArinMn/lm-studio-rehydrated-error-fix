# Security Policy

## Supported Versions

| Version | Supported |
|---|---|
| 1.0.x | ✅ |
| < 1.0 | ❌ |

## Reporting a Vulnerability

If you find a security vulnerability in this repo, **do not open a public issue**. Use GitHub's private vulnerability reporting: go to the repo's **Security** tab → **Report a vulnerability**. The maintainer will be notified privately and can fix the issue before it is disclosed.

Please include:

- A description of the vulnerability and its impact.
- Steps to reproduce it.
- Any suggested fix, if you have one.

## Scope

This repo is documentation and a single read-mostly PowerShell check script (`check-nul.ps1`). The script:

- Only reads files under the `.lmstudio` folder (or the folder passed with `-LmStudioRoot`).
- Only renames files when run with `-Rename`, and only files it has measured as corrupt (empty or containing NUL bytes). It never deletes anything.
- Never sends data anywhere and never runs network calls.

## Credentials

This repo contains no credentials, tokens, or API keys, and it never asks for any. During the original troubleshooting, `ng-mcp.json` / `mcp.json` files containing live GitHub and Meta API credentials were pasted into a chat session. Any credential that was exposed that way should be **rotated / revoked** where it was created, and the MCP configs updated with the new values. Never paste a config file containing credentials into a chat, an issue, or a discussion in this repo — check it for credentials first.
