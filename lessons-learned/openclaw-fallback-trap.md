# openclaw-fallback-trap.md

**Rule:** Do NOT add a quota-bound fallback model behind a Pro auth on a single-user setup. Keep `model.fallbacks: []`.

**Why:** A free-tier `google/gemini-2.5-flash` fallback exhausted Google's daily quota in ~2 hours under normal use. Each subsequent inference attempt failed → stuck-turn cascade → near-SIGTERM. The auth-state cooldown (`feedback_openclaw_cooldown_bug`) made it worse.

**How to apply:** Phase 4's openclaw.json merge keeps Philip's empty `model.fallbacks: []`. If a future operator wants to "improve" this by adding a fallback, the fallback must be paid-tier with capacity at least matching primary, or the lesson repeats.

Source: openagent-connect/memory/feedback_openclaw_fallback_quota_trap.md
