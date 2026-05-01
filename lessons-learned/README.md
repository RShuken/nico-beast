# lessons-learned/ — distilled from past Intel-Mac and operator-side gotchas

Each file is a short rule + why + how-to-apply distilled from `openagent-connect/memory/feedback_*.md`. Claude Code on Beast reads these before each major install step (see `CLAUDE.md` "Read before each step").

| File | Trigger | Source memory |
|---|---|---|
| `openclaw-heartbeat.md` | Editing openclaw.json plugins.allow | feedback_openclaw_heartbeat_plugin_allow |
| `openclaw-fallback-trap.md` | Adding model fallbacks | feedback_openclaw_fallback_quota_trap |
| `openclaw-update-orphans-launchd.md` | Considering `openclaw update` | feedback_openclaw_update_orphans_launchd |
| `openclaw-stuck-run.md` | Seeing stuck-turn warnings | feedback_openclaw_stuck_run_session_quarantine |
| `codex-mini-not-supported.md` | Configuring Codex models | feedback_openclaw_chatgpt_codex_mini_unsupported |
| `heartbeat-must-be-fast.md` | Editing HEARTBEAT.md | feedback_openclaw_heartbeat_must_be_fast |
| `gog-keyring.md` | First gog install/auth | feedback_gog_keyring_password_required |
| `m4-vs-intel.md` | Anywhere a file mentions Intel-only constraints | (synthesized) |
