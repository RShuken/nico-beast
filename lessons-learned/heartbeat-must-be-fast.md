# heartbeat-must-be-fast.md

**Rule:** Tasks in `~/.openclaw/workspace/HEARTBEAT.md` MUST complete in under 30 seconds. Heavy work (Safari automation, image-optim, gpt-5.5 calls that loop) belongs in a dedicated periodic LaunchAgent, NOT in the heartbeat loop.

**Why:** The watchdog kills any heartbeat that exceeds 240s. A heavy heartbeat blows past that threshold, the gateway gets killed, kickstart loops.

**How to apply:** When migrating Philip's HEARTBEAT.md, audit each task. If it does Safari driving, image processing, or any LLM call expected to take >5s, move it to a dedicated daily/hourly LaunchAgent. The migration script does NOT do this audit automatically — Claude Code asks Nicolas before importing HEARTBEAT.md as-is.

Source: openagent-connect/memory/feedback_openclaw_heartbeat_must_be_fast.md
