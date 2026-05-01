# openclaw-update-orphans-launchd.md

**Rule:** Do NOT run `openclaw update` on macOS — it detaches the gateway from launchd, the daemon disappears from `launchctl list`, and the agent goes silent without an error.

**Why:** The 2026-04-29 update path SIGTERMs the gateway, swaps binaries, but does NOT re-bootstrap the LaunchAgent. Result: 21h outage on Philip until Ryan manually `launchctl bootstrap`-ed it.

**How to apply:** Pin the install to `--version 2026.4.23` (matches Philip). The Claude Code permissions on Beast (in `.claude/settings.local.json`) deny `openclaw update`. If the CLI offers an auto-update prompt, decline.

**Recovery if it happens:** `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.gateway.plist && launchctl kickstart gui/$(id -u)/ai.openclaw.gateway`.

Source: openagent-connect/memory/feedback_openclaw_update_orphans_launchd.md
