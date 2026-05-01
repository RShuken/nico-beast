# 07 — launchd bootstrap (render plists, load 4 of 6)

## Goal

Render the 6 OpenClaw plist templates from `deploy/launchd/` with Beast paths (`/Users/nicolasaubert`), copy them into `~/Library/LaunchAgents/`, and `launchctl bootstrap` 4 of 6. Leave `ai.openclaw.gateway` and `com.openclaw.remote-agent` unloaded — they wait until Phase 6 cutover when Philip's are stopped first.

## Steps

### 1. Render templates

```bash
cd ~/nico-beast
mkdir -p ~/Library/LaunchAgents

for tpl in deploy/launchd/ai.openclaw.*.plist.template deploy/launchd/com.openclaw.*.plist.template; do
  out_name=$(basename "$tpl" .template)
  HOME="$HOME" envsubst '${HOME}' < "$tpl" > "$HOME/Library/LaunchAgents/$out_name"
  echo "Rendered: ~/Library/LaunchAgents/$out_name"
done
```

Expected: 6 plists rendered.

### 2. Lint each plist

```bash
for plist in ~/Library/LaunchAgents/ai.openclaw.*.plist ~/Library/LaunchAgents/com.openclaw.*.plist; do
  plutil -lint "$plist"
done
```

Expected: each line says `OK`. Any error = template bug; stop and ask Ryan.

### 3. Confirm paths point at /Users/nicolasaubert

```bash
grep -h '/Users/' ~/Library/LaunchAgents/ai.openclaw.*.plist ~/Library/LaunchAgents/com.openclaw.*.plist | sort -u
```

Expected: every line contains `/Users/nicolasaubert/`. If you see `/Users/Didi/` anywhere, the env didn't substitute — stop and re-render.

### 4. Bootstrap 4 of 6 (NOT gateway, NOT remote-agent)

```bash
UID_NUM=$(id -u)
launchctl bootstrap gui/$UID_NUM ~/Library/LaunchAgents/ai.openclaw.node.plist
launchctl bootstrap gui/$UID_NUM ~/Library/LaunchAgents/ai.openclaw.regen-schema.plist
launchctl bootstrap gui/$UID_NUM ~/Library/LaunchAgents/ai.openclaw.reply-tracker.plist
launchctl bootstrap gui/$UID_NUM ~/Library/LaunchAgents/ai.openclaw.stuck-turn-watchdog.plist
```

Verify:

```bash
launchctl print gui/$UID_NUM/ai.openclaw.node | head -5
```

Expected: state is `running` (or `waiting` for the cron-scheduled ones).

### 5. Confirm gateway and remote-agent are NOT loaded

```bash
launchctl print gui/$UID_NUM/ai.openclaw.gateway 2>&1 | head -2
launchctl print gui/$UID_NUM/com.openclaw.remote-agent 2>&1 | head -2
```

Expected: both say `Could not find service "..." in domain for ...` — i.e. not loaded. Good. They wait for Phase 6.

## Exit criterion

`launchctl print gui/$(id -u) | grep openclaw` shows 4 services (node, regen-schema, reply-tracker, stuck-turn-watchdog). gateway and remote-agent are absent.
