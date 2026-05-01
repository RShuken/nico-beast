#!/usr/bin/env bash
# export-from-philip.sh — runs ON Philip (Intel mac mini, user 'Didi'),
# stops all OpenClaw LaunchAgents, snapshots the CRM, tars the right paths,
# encrypts with the Beast pubkey, and outputs ~/philip-export-YYYY-MM-DD.tar.age.
#
# Usage (typically run via OAC /exec from Ryan's machine):
#   BEAST_AGE_PUBKEY="age1..." ./export-from-philip.sh
#
# Or with --dry-run to validate inputs without stopping daemons or writing output:
#   BEAST_AGE_PUBKEY="age1..." ./export-from-philip.sh --dry-run
set -euo pipefail

BEAST_AGE_PUBKEY="${BEAST_AGE_PUBKEY:-}"
DRY_RUN=0
if [ "${1:-}" = "--dry-run" ]; then
  DRY_RUN=1
fi

if [ -z "$BEAST_AGE_PUBKEY" ]; then
  echo "ERROR: BEAST_AGE_PUBKEY env var is required (Beast's age recipient pubkey)" >&2
  exit 2
fi
if ! [[ "$BEAST_AGE_PUBKEY" =~ ^age1[a-z0-9]{58}$ ]]; then
  echo "ERROR: BEAST_AGE_PUBKEY does not look like a valid age pubkey: $BEAST_AGE_PUBKEY" >&2
  exit 2
fi

DATE_STAMP=$(date -u +%Y-%m-%d)
RAW_TGZ="$HOME/philip-export-raw-$DATE_STAMP.tar.gz"
ENC_OUT="$HOME/philip-export-$DATE_STAMP.tar.age"
STAGE_DIR="$HOME/.philip-export-stage"

LAUNCH_LABELS=(
  ai.openclaw.gateway
  ai.openclaw.node
  com.openclaw.remote-agent
  ai.openclaw.regen-schema
  ai.openclaw.reply-tracker
  ai.openclaw.stuck-turn-watchdog
)

UID_NUM=$(id -u)

log() { printf '[export-from-philip] %s\n' "$*"; }

log "user=$(whoami) home=$HOME date=$DATE_STAMP dry_run=$DRY_RUN"

# Step 1: capture deviceId, version, snapshot row counts (BEFORE stopping daemons).
log "capturing pre-export snapshot metadata"
mkdir -p "$STAGE_DIR"
cp "$HOME/.openclaw-remote/config.json" "$STAGE_DIR/" 2>/dev/null || true

DEVICE_ID=""
if [ -f "$HOME/.openclaw-remote/config.json" ]; then
  DEVICE_ID=$(jq -r '.deviceId // empty' "$HOME/.openclaw-remote/config.json" 2>/dev/null || echo "")
fi
echo "$DEVICE_ID" > "$STAGE_DIR/deviceId.txt"

if [ -x "$HOME/.openclaw/bin/openclaw" ]; then
  "$HOME/.openclaw/bin/openclaw" --version > "$STAGE_DIR/philip-version.txt" 2>&1 || echo "unknown" > "$STAGE_DIR/philip-version.txt"
else
  echo "openclaw binary not found" > "$STAGE_DIR/philip-version.txt"
fi

# Snapshot row counts on the live DB BEFORE any daemon stop, so we can compare apples-to-apples.
CRM_DB="$HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite"
if [ -f "$CRM_DB" ]; then
  : > "$STAGE_DIR/snapshot-counts.txt"
  for tbl in prospect_watchlist epsilon_campaign_sends suppliers clients financial_tracking_rules; do
    count=$(sqlite3 "$CRM_DB" "SELECT count(*) FROM $tbl;" 2>/dev/null || echo "missing")
    echo "$tbl=$count" >> "$STAGE_DIR/snapshot-counts.txt"
  done
  log "captured snapshot-counts.txt:"
  sed 's/^/  /' "$STAGE_DIR/snapshot-counts.txt"
else
  echo "ERROR: CRM sqlite not found at $CRM_DB" >&2
  exit 3
fi

if [ "$DRY_RUN" = "1" ]; then
  log "DRY RUN: would now stop daemons, tar, encrypt. Stopping here."
  log "stage dir for inspection: $STAGE_DIR"
  exit 0
fi

# Step 2: stop ALL LaunchAgents cleanly.
log "stopping LaunchAgents"
for label in "${LAUNCH_LABELS[@]}"; do
  launchctl bootout "gui/$UID_NUM/$label" 2>/dev/null || log "  $label already stopped"
done

# Step 3: confirm no openclaw processes survive.
sleep 3
if pgrep -f openclaw >/dev/null 2>&1; then
  log "openclaw processes still alive — sending SIGTERM"
  pkill -TERM -f openclaw || true
  sleep 5
  if pgrep -f openclaw >/dev/null 2>&1; then
    echo "ERROR: openclaw processes still running after SIGTERM. Aborting export." >&2
    pgrep -af openclaw >&2
    exit 4
  fi
fi
log "all openclaw processes stopped"

# Step 4: sqlite .backup (consistent snapshot, not a raw file copy).
log "snapshotting CRM via sqlite3 .backup"
sqlite3 "$CRM_DB" ".backup '$STAGE_DIR/nicolas_crm.sqlite'"
IC_RESULT=$(sqlite3 "$STAGE_DIR/nicolas_crm.sqlite" "PRAGMA integrity_check;")
if [ "$IC_RESULT" != "ok" ]; then
  echo "ERROR: CRM backup integrity_check failed:" >&2
  echo "$IC_RESULT" | head -10 >&2
  exit 5
fi
log "CRM backup integrity_check: ok"

# Step 4b: copy quarantine/ into stage if it exists (forensic reference, not loaded by Beast)
if [ -d "$HOME/.openclaw/quarantine" ] && [ -n "$(ls -A "$HOME/.openclaw/quarantine" 2>/dev/null)" ]; then
  log "copying ~/.openclaw/quarantine/ into stage (non-empty)"
  cp -R "$HOME/.openclaw/quarantine" "$STAGE_DIR/quarantine"
fi

# Step 5: tar the right paths.
log "tarring relevant paths"
tar -czf "$RAW_TGZ" \
  --exclude="Users/$(whoami)/.openclaw/tools" \
  --exclude="Users/$(whoami)/.openclaw/bin" \
  --exclude="Users/$(whoami)/.openclaw/logs" \
  -C / \
  "Users/$(whoami)/.openclaw/workspace" \
  "Users/$(whoami)/.openclaw/openclaw.json" \
  "Users/$(whoami)/.openclaw/scripts" \
  "Users/$(whoami)/.openclaw/sessions" \
  "Users/$(whoami)/.openclaw-remote/config.json" \
  "Users/$(whoami)/Library/LaunchAgents/ai.openclaw.gateway.plist" \
  "Users/$(whoami)/Library/LaunchAgents/ai.openclaw.node.plist" \
  "Users/$(whoami)/Library/LaunchAgents/com.openclaw.remote-agent.plist" \
  "Users/$(whoami)/Library/LaunchAgents/ai.openclaw.regen-schema.plist" \
  "Users/$(whoami)/Library/LaunchAgents/ai.openclaw.reply-tracker.plist" \
  "Users/$(whoami)/Library/LaunchAgents/ai.openclaw.stuck-turn-watchdog.plist" \
  "Users/$(whoami)/.config/gog" \
  "Users/$(whoami)/.zshenv" \
  -C "$STAGE_DIR" snapshot-counts.txt deviceId.txt philip-version.txt $([ -d "$STAGE_DIR/quarantine" ] && echo quarantine)

ls -lh "$RAW_TGZ"

# Step 6: age-encrypt to Beast's pubkey.
log "age-encrypting to BEAST_AGE_PUBKEY"
age -r "$BEAST_AGE_PUBKEY" -o "$ENC_OUT" "$RAW_TGZ"
ls -lh "$ENC_OUT"

# Step 7: shred the raw tarball.
log "shredding raw tarball"
if command -v shred >/dev/null 2>&1; then
  shred -u "$RAW_TGZ"
else
  # macOS doesn't ship shred by default; rm is acceptable here since we're about to re-bootstrap anyway
  rm -f "$RAW_TGZ"
fi

# Step 8: re-bootstrap LaunchAgents (Philip back online until cutover).
log "re-bootstrapping LaunchAgents"
for label in "${LAUNCH_LABELS[@]}"; do
  plist="$HOME/Library/LaunchAgents/$label.plist"
  if [ -f "$plist" ]; then
    launchctl bootstrap "gui/$UID_NUM" "$plist" 2>/dev/null || log "  $label bootstrap failed (may already be running)"
  fi
done

log "DONE. Encrypted export: $ENC_OUT"
log "Hand this file to Beast via scp:"
log "  scp $(whoami)@<philip-lan-ip>:$ENC_OUT ~/migration-archive/"
