# 04 — Codex auth (fresh OAuth on Beast)

## Goal

Get Beast authed against ChatGPT Pro using `nicolasaubert78@hotmail.com`, with `gpt-5.5` as the available model. Old Philip token stays valid until cutover; we do not revoke it here.

> **READ FIRST:** `lessons-learned/codex-mini-not-supported.md` — ChatGPT-account Codex auth does NOT expose `-codex-mini` or `-codex-max` despite what `capability model list` claims. Only `gpt-5.5` is reliable.

## Steps

### 1. Run the Codex auth flow

```bash
~/.openclaw/bin/openclaw auth add openai-codex
```

The CLI prints an OAuth URL. Open it in Beast's browser. **Nicolas must sign in with `nicolasaubert78@hotmail.com`** (not any other Google/Apple/MS account that might be auto-suggested).

After signing in, the CLI catches the redirect and writes the token under `~/.openclaw/auth/`.

### 2. Verify the auth profile

```bash
~/.openclaw/bin/openclaw auth list
```

Expected: shows `openai-codex:nicolasaubert78@hotmail.com`.

### 3. Probe the gpt-5.5 model

```bash
~/.openclaw/bin/openclaw model run --provider openai-codex --model openai-codex/gpt-5.5 --prompt "say one"
```

Expected: a response that begins with "one" (case-insensitive). Anything else means auth or model routing is wrong; stop and ask Ryan.

### 4. Do NOT probe -codex-mini or -codex-max

`capability model list` will lie and claim these are available on this auth. They are not (see lesson). The base config from Philip uses `openai-codex/gpt-5.5` for both `model.primary` and `agents.defaults.heartbeat.model` — leave it that way.

### 5. Do NOT add fallbacks

Philip's config has `model.fallbacks: []` intentionally — see `lessons-learned/openclaw-fallback-trap.md`. Adding a free-tier Gemini fallback caused a quota cascade. Beast inherits the empty fallback list; do not "improve" it.

## Exit criterion

`openclaw model run --prompt "say one"` returns "one..." and `openclaw auth list` shows the new profile.
