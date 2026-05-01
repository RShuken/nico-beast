# openclaw-stuck-run.md

**Rule:** When you see "stuck session age=Ns" in `gateway.err.log` or the watchdog alerts, do NOT just `launchctl kickstart` the gateway. Quarantine the offending session FIRST, then kickstart.

**Why:** The same runId retries with the cached old model after kickstart. Without quarantining, you re-enter the stuck state immediately.

**How to apply:**
1. `mv ~/.openclaw/sessions/<runId>.* ~/.openclaw/quarantine/` (creating quarantine/ if needed).
2. `launchctl kickstart -kp gui/$(id -u)/ai.openclaw.gateway`.
3. Verify `launchctl list | grep openclaw` — gateway should be re-bootstrapped, not just restarted.

Source: openagent-connect/memory/feedback_openclaw_stuck_run_session_quarantine.md
