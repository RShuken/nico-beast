# 06 — Telegram pairing (verify config, do NOT start polling)

## Goal

Confirm that after Phase 4's migration, `openclaw.json` on Beast has the right Telegram bot config (`@alex_9000_bot`, chat `6929245940`), and the Beast gateway is ready to take over polling — but **do not start polling yet**. Philip is still polling. Two pollers on the same bot token = stuck/dropped messages.

## Steps

### 1. Verify openclaw.json has the Telegram channel

```bash
jq '.channels.telegram' ~/.openclaw/openclaw.json
```

Expected: an object containing `bot_username: "alex_9000_bot"` (or the bot id `8791257867`) and chat ids including `6929245940`. If empty/missing, Phase 4 didn't apply correctly — stop and re-run `migration/apply-migration.sh`.

### 2. Confirm the bot token still resolves

Get the bot token from `~/.openclaw/openclaw.json` (don't echo to logs):

```bash
TG_TOKEN=$(jq -r '.channels.telegram.token' ~/.openclaw/openclaw.json)
curl -s "https://api.telegram.org/bot${TG_TOKEN}/getMe" | jq '.result.username'
```

Expected: `"alex_9000_bot"`.

### 3. Confirm there's no webhook conflict

```bash
curl -s "https://api.telegram.org/bot${TG_TOKEN}/getWebhookInfo" | jq '{url, pending_update_count}'
```

Expected: `url: ""` (we use polling, not webhook). `pending_update_count` may be high — that's fine, those updates flow to whichever process is polling. Right now that's Philip.

### 4. Do NOT call `openclaw start --channel telegram` here

Phase 5 step 7 (launchd bootstrap) will load the gateway plist, but with `gateway` left **unloaded** until Phase 6 cutover. Polling only starts when Phase 6 step 19 bootstraps `ai.openclaw.gateway.plist` AFTER Philip's gateway is stopped.

## Exit criterion

`jq '.channels.telegram.bot_username'` returns `"alex_9000_bot"` and `getMe` confirms the token is live. Beast is **not** polling.