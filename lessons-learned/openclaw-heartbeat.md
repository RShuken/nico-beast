# openclaw-heartbeat.md

**Rule:** Heartbeat config goes under `agents.defaults.heartbeat` in `openclaw.json`. It is **NOT** a plugin id — putting `"heartbeat"` in `plugins.allow` crashes the gateway in a SIGTERM loop.

**Why:** OpenClaw's heartbeat is implemented as a built-in agent feature, not a pluggable extension. The plugin loader sees an unknown id, errors out during init, and the gateway can't recover, kickstart-looping forever.

**How to apply:** When merging Philip's `openclaw.json` onto Beast (Phase 4), check that `plugins.allow` contains only `["lossless-claw", "memory-core", "openai", "telegram"]` and that `agents.defaults.heartbeat.model` is set. Never edit either to "fix" what isn't broken.

**Recovery if it happens:** `launchctl bootout gui/$(id -u)/ai.openclaw.gateway` → edit openclaw.json → remove `heartbeat` from plugins.allow → bootstrap.

Source: openagent-connect/memory/feedback_openclaw_heartbeat_plugin_allow.md
