# codex-mini-not-supported.md

**Rule:** With ChatGPT-account Codex auth (the OAuth flow we use here), only `openai-codex/gpt-5.5` is reliable. `gpt-5.1-codex-mini` and `gpt-5.5-codex-max` are listed by `capability model list` but **fail at runtime**.

**Why:** `capability model list` reports what the underlying API advertises; the ChatGPT-Pro auth path doesn't expose mini/max variants even though the catalog claims it does. Heartbeat configured to mini will crash in a SIGTERM loop.

**How to apply:** Both `model.primary` and `agents.defaults.heartbeat.model` use `openai-codex/gpt-5.5`. Always probe `model run --prompt one` after any config change before bootstrapping daemons.

Source: openagent-connect/memory/feedback_openclaw_chatgpt_codex_mini_unsupported.md
