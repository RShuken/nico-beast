# 03 — Claude Code config on Beast

## Goal

Make sure Claude Code on Beast has the permissions and context it needs to drive the rest of the install. Nicolas owns the Claude Code subscription on Beast.

## Steps

### 1. Verify Claude Code is logged in

In the Claude Code session:

```
/login
```

If already logged in, it shows Nicolas's email. If not, walk through the login flow.

### 2. Confirm working directory

```bash
pwd
```

Expected: `/Users/nicolasaubert/nico-beast`.

### 3. Set up settings.local.json with the permissions Claude Code needs

This avoids prompting Nicolas for permission on every step. Nicolas reviews and accepts these once.

Create `~/nico-beast/.claude/settings.local.json`:

```json
{
  "permissions": {
    "allow": [
      "Bash(brew install:*)",
      "Bash(curl -fsSL https://install.openclaw.ai/*)",
      "Bash(~/.openclaw/bin/openclaw:*)",
      "Bash(launchctl bootstrap:*)",
      "Bash(launchctl bootout:*)",
      "Bash(launchctl print:*)",
      "Bash(launchctl kickstart:*)",
      "Bash(plutil -lint:*)",
      "Bash(envsubst:*)",
      "Bash(scp:*)",
      "Bash(age:*)",
      "Bash(tar:*)",
      "Bash(sqlite3:*)",
      "Bash(jq:*)",
      "Bash(file:*)",
      "Bash(which:*)",
      "Bash(pgrep:*)",
      "Read(~/.openclaw/**)",
      "Read(~/migration-archive/**)",
      "Read(~/Library/LaunchAgents/*)",
      "Write(~/.openclaw/**)",
      "Write(~/migration-archive/**)",
      "Write(~/Library/LaunchAgents/*)"
    ],
    "ask": [
      "Bash(curl:*)",
      "Bash(gog:*)",
      "Bash(launchctl unload:*)"
    ],
    "deny": [
      "Bash(rm -rf /:*)",
      "Bash(sudo:*)",
      "Bash(openclaw update:*)"
    ]
  }
}
```

### 4. Restart the Claude Code session so settings take effect

Exit Claude Code (`/exit`), then `claude` again.

## Exit criterion

`/permissions` in Claude Code shows the new allow/ask/deny lists. The `openclaw update` command is in the deny list (see `lessons-learned/openclaw-update-orphans-launchd.md`).
