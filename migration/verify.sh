#!/usr/bin/env bash
# verify.sh — runs ON Beast after Phase 4 + Phase 5. Sanity-checks the
# migration. Exits 0 to gate Phase 6 cutover; non-zero blocks cutover.
set -euo pipefail

BEAST_HOME="$HOME"
DB="$BEAST_HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite"
SNAPSHOT_DIR="$BEAST_HOME/.openclaw/migration-source"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "  ok: $*"; }

echo "=== verify.sh on $(hostname) ==="
echo "BEAST_HOME=$BEAST_HOME"

# === 1. CRM integrity & row counts ===
echo "[1/5] CRM integrity & counts"
[ -f "$DB" ] || fail "CRM sqlite missing at $DB"
[ "$(sqlite3 "$DB" 'PRAGMA integrity_check;')" = "ok" ] || fail "CRM PRAGMA integrity_check != ok"
ok "CRM integrity ok"

[ -f "$SNAPSHOT_DIR/snapshot-counts.txt" ] || fail "snapshot-counts.txt missing at $SNAPSHOT_DIR"
while IFS='=' read -r tbl expected; do
  [ -z "$tbl" ] && continue
  got=$(sqlite3 "$DB" "SELECT count(*) FROM $tbl;" 2>/dev/null || echo "missing")
  if [ "$got" != "$expected" ]; then
    fail "$tbl row count: got $got, expected $expected"
  fi
  ok "$tbl=$got"
done < "$SNAPSHOT_DIR/snapshot-counts.txt"

# === 2. Workspace files present ===
echo "[2/5] Workspace files"
for f in IDENTITY SOUL USER MEMORY AGENTS HEARTBEAT TOOLS; do
  path="$BEAST_HOME/.openclaw/workspace/$f.md"
  [ -s "$path" ] || fail "$f.md missing or empty at $path"
done
ok "all 7 standard workspace files present and non-empty"

# === 3. Health & process ===
echo "[3/5] Health & process"
[ -x "$BEAST_HOME/.openclaw/bin/openclaw" ] || fail "openclaw binary not found"
health=$("$BEAST_HOME/.openclaw/bin/openclaw" health 2>&1 || echo "FAILED")
echo "$health" | grep -q OK || fail "openclaw health != OK (got: $health)"
ok "openclaw health OK"

# Codex round-trip
prompt_out=$("$BEAST_HOME/.openclaw/bin/openclaw" model run --provider openai-codex --model openai-codex/gpt-5.5 --prompt "say one" 2>&1 || echo "FAILED")
echo "$prompt_out" | grep -qi one || fail "Codex prompt did not return 'one' (got: $prompt_out)"
ok "Codex gpt-5.5 round-trip"

# === 4. Telegram config (offline check, no polling) ===
echo "[4/5] Telegram config"
oc_json="$BEAST_HOME/.openclaw/openclaw.json"
[ -f "$oc_json" ] || fail "openclaw.json missing"
bot=$(jq -r '.channels.telegram.bot_username // empty' "$oc_json")
[ "$bot" = "alex_9000_bot" ] || fail "expected bot_username=alex_9000_bot, got $bot"
ok "openclaw.json has alex_9000_bot"

token=$(jq -r '.channels.telegram.token // empty' "$oc_json")
[ -n "$token" ] || fail "Telegram token missing in openclaw.json"
tg_user=$(curl -s "https://api.telegram.org/bot${token}/getMe" | jq -r '.result.username // empty')
[ "$tg_user" = "alex_9000_bot" ] || fail "Telegram getMe returned $tg_user, expected alex_9000_bot"
ok "Telegram token live; username confirmed"

# === 5. LaunchAgent state (4 loaded, gateway+remote-agent NOT loaded) ===
echo "[5/5] LaunchAgent state"
UID_NUM=$(id -u)
for label in ai.openclaw.node ai.openclaw.regen-schema ai.openclaw.reply-tracker ai.openclaw.stuck-turn-watchdog; do
  state=$(launchctl print "gui/$UID_NUM/$label" 2>/dev/null | grep -E 'state =' | head -1 || echo "missing")
  echo "$state" | grep -q "running\|waiting" || fail "$label not running/waiting (got: $state)"
  ok "$label loaded"
done
# Gateway + remote-agent should NOT be loaded yet
for label in ai.openclaw.gateway com.openclaw.remote-agent; do
  if launchctl print "gui/$UID_NUM/$label" >/dev/null 2>&1; then
    fail "$label is already loaded — Phase 6 cutover should load it AFTER Philip stops"
  fi
done
ok "gateway + remote-agent are not loaded (waiting for cutover)"

echo ""
echo "=== ALL VERIFY CHECKS PASSED — cutover gate OPEN ==="
exit 0
