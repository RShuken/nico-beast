# 02 — OpenClaw install (arm64, user-prefix, no sudo)

## Goal

Install OpenClaw on Beast under `/Users/nicolasaubert/.openclaw/` with arm64 binaries and arm64 Node 22. Match Philip's version exactly (`2026.4.23`) so the migrated CRM and config decode without version drift.

> **READ FIRST:** `lessons-learned/openclaw-update-orphans-launchd.md` and `lessons-learned/m4-vs-intel.md`.

## Steps

### 1. Install OpenClaw via the install-cli.sh installer

```bash
curl -fsSL https://install.openclaw.ai/install-cli.sh | bash -s -- --accept-risk --version 2026.4.23
```

The `--accept-risk` flag accepts the user-prefix (no-sudo) install at `~/.openclaw/`. The `--version` pin avoids a casual auto-update (see `lessons-learned/openclaw-update-orphans-launchd.md`).

### 2. Verify the install

```bash
~/.openclaw/bin/openclaw --version
file ~/.openclaw/tools/node-*/bin/node
```

Expected: 
- `OpenClaw 2026.4.23 (...)` (matches Philip's version).
- `Mach-O 64-bit executable arm64` — **must say arm64**, not `x86_64`.

If `file` says `x86_64`, stop. The installer pulled the wrong arch. Ask Ryan.

### 3. Add OpenClaw to PATH

```bash
echo 'export PATH="$HOME/.openclaw/bin:$PATH"' >> ~/.zshrc
exec zsh
which openclaw
```

Expected: `/Users/nicolasaubert/.openclaw/bin/openclaw`.

### 4. Confirm the daemon binary is also arm64

```bash
file ~/.openclaw/bin/openclaw-gateway 2>/dev/null || file ~/.openclaw/lib/openclaw-gateway 2>/dev/null
```

Expected: arm64.

## Exit criterion

`openclaw --version` returns `2026.4.23` and all binaries are arm64. **Do NOT run `openclaw update` even if it offers** — the LaunchAgent setup would orphan (see `lessons-learned/openclaw-update-orphans-launchd.md`).

## Notes

- We are NOT yet creating `~/.openclaw/openclaw.json` content — Phase 4 (migration) will write Philip's adapted config in. Phase 3 only creates an empty/default config that Phase 4 overlays.
- We are NOT yet bootstrapping any LaunchAgent — that's Phase 5.
