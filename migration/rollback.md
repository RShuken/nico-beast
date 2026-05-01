# rollback.md — what to do when verify.sh fails (or Beast misbehaves post-cutover)

## Case A: verify.sh fails BEFORE cutover (Phase 6 not yet executed)

This is the easy case. Philip is still polling Telegram, still running CRM crons, still serving Nicolas. Nothing user-visible has changed.

1. **Do not** stop any Philip LaunchAgent. Philip stays primary.
2. Read the FAIL line. Common modes:
   - `CRM integrity check != ok` → `apply-migration.sh` aborted partway, or the source CRM was being written during tar. Re-run `export-from-philip.sh` after confirming all 6 LaunchAgents are stopped.
   - `Codex prompt did not return 'one'` → fresh OAuth on Beast didn't complete. Redo `install/04-codex-auth.md`.
   - `Telegram getMe returned X, expected alex_9000_bot` → bot token in `openclaw.json` is wrong. Investigate; likely apply-migration.sh didn't merge the channel correctly. Re-run.
   - `gateway is already loaded` → someone bootstrapped it early. `launchctl bootout gui/$(id -u)/ai.openclaw.gateway`.
3. Fix the root cause. Re-run `apply-migration.sh` (idempotent) and `verify.sh`. Loop until `verify.sh` exits 0.
4. Only then proceed to Phase 6 step 18.

## Case B: cutover happened, Beast is broken in production within 24 hours

Beast IS Phillip now. Telegram messages going to Beast may be lost or unanswered. CRM writes happening on Beast won't replay onto Philip if we roll back.

**Decision tree:**

- **Severity 1 — totally down (no Telegram response, no CRM access)**: roll back to Philip immediately.
- **Severity 2 — partial (e.g. one cron broken, but Telegram works)**: fix forward on Beast. Don't roll back; minor breakage is normal first-day.
- **Severity 3 — cosmetic**: ignore, fix later.

### Severity 1 rollback procedure

On Beast:
```bash
launchctl bootout gui/$(id -u)/ai.openclaw.gateway
launchctl bootout gui/$(id -u)/com.openclaw.remote-agent
```

On Philip (via Ryan's OAC `/exec`, but note: Philip's remote-agent has been booted out already at cutover, so OAC may not work — Ryan may need to physically/SSH access Philip to re-bootstrap remote-agent first):
```bash
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.openclaw.remote-agent.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.gateway.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.node.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.regen-schema.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.reply-tracker.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.stuck-turn-watchdog.plist
```

Verify Philip is back: `~/.openclaw/bin/openclaw health` → `OK`. Send Telegram test from Nicolas's phone. Echo back from Philip = rollback complete.

### Caveat: CRM divergence

Any CRM rows that Beast wrote between cutover and rollback are on Beast's sqlite, not Philip's. After rollback:

1. Stop all LaunchAgents on Beast.
2. `sqlite3 ~/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite ".dump" > /tmp/beast-divergence.sql` on Beast.
3. Diff against Philip's CRM via `git diff` style. Manually replay the new rows onto Philip.
4. If divergence is large, this is painful. Mitigation upstream: keep cutover window in low-traffic time and hold off on prospecting sends until Beast has been live for 1 day.

## Case C: cutover happened, Beast is fine, but you want to roll forward more carefully

Don't. Beast is the new source of truth. Use Beast.
