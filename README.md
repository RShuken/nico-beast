# Nico-Beast — OpenClaw stack for Nicolas Aubert's M4 Mac mini

This repo is a forked-and-stripped Flynn baseline tuned for **arm64** on **48 GB RAM**, used to migrate Nicolas Aubert's running OpenClaw deployment from his old Intel Mac mini ("Philip") onto a brand-new M4 Mac mini ("Beast").

It is a one-time, one-client install runbook plus migration scripts plus carried-forward lessons. It is **not** a generic any-client M4 framework.

## Audience

- **Nicolas** at the keyboard on Beast, driving Claude Code through `INSTALL.md`.
- **Ryan** (operator) plugged in via OAC, on standby for `/exec` rescue.

## Quick start (on Beast)

```bash
git clone <this-repo-url> ~/nico-beast
cd ~/nico-beast
claude  # opens Claude Code; first prompt: "Read INSTALL.md and walk me through it."
```

## Layout

- `INSTALL.md` — master runbook. Claude Code reads top-to-bottom.
- `install/` — per-step install docs (prereqs, OpenClaw, Codex, gog, Telegram, launchd).
- `migration/` — Philip→Beast data migration scripts (export, apply, verify, rollback).
- `lessons-learned/` — reference docs distilled from past Intel-Mac deploy gotchas; Claude Code reads these to avoid repeating mistakes.
- `templates/` — the Phillip persona workspace skeleton (IDENTITY/SOUL/MEMORY/etc.) and a base `openclaw.json`.
- `deploy/launchd/` — plist templates rendered with Beast paths during install.
- `tools/bin/` — generic versions of helper scripts (stuck-turn watchdog).
- `tests/` — smoke tests for the install + migration scripts (run on Ryan's machine before shipping).

## Source

Forked from `flyn-agent` `main` at commit `7ac14f8` (2026-05-01).
