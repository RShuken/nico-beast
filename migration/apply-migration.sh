#!/usr/bin/env bash
# apply-migration.sh — runs ON Beast (M4 mac mini, user 'nicolasaubert').
# Reads the staged Philip snapshot from $MIGRATION_SOURCE (default:
# $HOME/migration-archive/philip-2026-05-01) and overlays workspace +
# CRM + gog tokens onto the fresh Beast install. Idempotent on re-run.
#
# Usage:
#   ./apply-migration.sh                                  # uses default source
#   MIGRATION_SOURCE=/path/to/snapshot ./apply-migration.sh
#   ./apply-migration.sh /path/to/philip-export.tar.age   # decrypts then applies
set -euo pipefail

PHILIP_USER="Didi"   # Philip's macOS user
BEAST_USER="$(whoami)"
BEAST_HOME="$HOME"

MIGRATION_SOURCE="${MIGRATION_SOURCE:-$BEAST_HOME/migration-archive/philip-$(date -u +%Y-%m-%d)}"

# If first arg is a .tar.age file, decrypt+extract first.
if [ -n "${1:-}" ] && [ -f "${1:-}" ] && [[ "${1:-}" == *.tar.age ]]; then
  enc="$1"
  out_dir="$BEAST_HOME/migration-archive/philip-$(date -u +%Y-%m-%d)"
  echo "[apply-migration] decrypting $enc to $out_dir"
  mkdir -p "$out_dir"
  age -d -i "$BEAST_HOME/.config/age/beast-migration.key" "$enc" | tar -xzf - -C "$out_dir"
  MIGRATION_SOURCE="$out_dir"
fi

if [ ! -d "$MIGRATION_SOURCE" ]; then
  echo "ERROR: MIGRATION_SOURCE not found: $MIGRATION_SOURCE" >&2
  exit 2
fi

PHILIP_OPENCLAW="$MIGRATION_SOURCE/Users/$PHILIP_USER/.openclaw"
PHILIP_OPENCLAW_REMOTE="$MIGRATION_SOURCE/Users/$PHILIP_USER/.openclaw-remote"
PHILIP_GOG="$MIGRATION_SOURCE/Users/$PHILIP_USER/.config/gog"
PHILIP_ZSHENV="$MIGRATION_SOURCE/Users/$PHILIP_USER/.zshenv"

log() { printf '[apply-migration] %s\n' "$*"; }

log "source=$MIGRATION_SOURCE"
log "target home=$BEAST_HOME (user=$BEAST_USER)"

# Sanity: required files exist (philip-snapshot.md contract).
for required in \
  "$PHILIP_OPENCLAW/workspace/IDENTITY.md" \
  "$PHILIP_OPENCLAW/workspace/business_crm/data/nicolas_crm.sqlite" \
  "$PHILIP_OPENCLAW/openclaw.json"
do
  if [ ! -f "$required" ]; then
    echo "ERROR: missing expected file in snapshot: $required" >&2
    exit 3
  fi
done

# CRM sanity check before we copy anything.
log "checking CRM integrity in source"
src_integrity=$(sqlite3 "$PHILIP_OPENCLAW/workspace/business_crm/data/nicolas_crm.sqlite" "PRAGMA integrity_check;")
if [ "$src_integrity" != "ok" ]; then
  echo "ERROR: source CRM PRAGMA integrity_check = $src_integrity (expected 'ok')" >&2
  exit 4
fi

# Step 1: copy workspace verbatim (overwrites templates from Phase 3).
log "copying workspace/"
mkdir -p "$BEAST_HOME/.openclaw"
cp -R "$PHILIP_OPENCLAW/workspace" "$BEAST_HOME/.openclaw/"

# Step 2: copy openclaw scripts dir if present.
if [ -d "$PHILIP_OPENCLAW/scripts" ]; then
  log "copying ~/.openclaw/scripts/"
  cp -R "$PHILIP_OPENCLAW/scripts" "$BEAST_HOME/.openclaw/"
fi

# Step 3: copy gog token store.
if [ -d "$PHILIP_GOG" ]; then
  log "copying ~/.config/gog/"
  mkdir -p "$BEAST_HOME/.config"
  cp -R "$PHILIP_GOG" "$BEAST_HOME/.config/"
fi

# Step 4: propagate GOG_KEYRING_PASSWORD line from Philip's .zshenv into Beast's.
if [ -f "$PHILIP_ZSHENV" ]; then
  log "propagating GOG_KEYRING_PASSWORD from Philip's .zshenv"
  philip_keyring_line=$(grep -E '^export GOG_KEYRING_PASSWORD=' "$PHILIP_ZSHENV" || true)
  if [ -n "$philip_keyring_line" ]; then
    if [ -f "$BEAST_HOME/.zshenv" ]; then
      # Replace any existing GOG_KEYRING_PASSWORD line (from Phase 3 placeholder)
      sed -i.bak '/^export GOG_KEYRING_PASSWORD=/d' "$BEAST_HOME/.zshenv" && rm -f "$BEAST_HOME/.zshenv.bak"
    fi
    echo "$philip_keyring_line" >> "$BEAST_HOME/.zshenv"
  fi
fi

# Step 5: translate openclaw.json paths.
log "merging openclaw.json with Beast paths"
SRC_JSON="$PHILIP_OPENCLAW/openclaw.json"
DST_JSON="$BEAST_HOME/.openclaw/openclaw.json"

# Translate /Users/Didi → /Users/nicolasaubert via jq+sed (sed for path strings inside JSON values).
sed -e "s|/Users/$PHILIP_USER|/Users/$BEAST_USER|g" "$SRC_JSON" > "$DST_JSON.philip"

# Validate JSON before swapping in.
if ! jq -e . "$DST_JSON.philip" >/dev/null 2>&1; then
  echo "ERROR: translated openclaw.json failed JSON parse" >&2
  exit 5
fi

mv "$DST_JSON.philip" "$DST_JSON"
log "  openclaw.json now references /Users/$BEAST_USER"

# Step 6: do NOT copy Philip's plists from ~/Library/LaunchAgents/.
# Phase 5 (install/07-launchd-bootstrap.md) renders fresh ones from
# deploy/launchd/*.template with Beast paths. Confirm we didn't sneak any in.
log "skipping Philip's LaunchAgents plists (rendered fresh in Phase 5)"

# Step 7: copy openclaw-remote config (deviceId, server URL, etc.)
if [ -f "$PHILIP_OPENCLAW_REMOTE/config.json" ]; then
  log "copying ~/.openclaw-remote/config.json (will be overwritten if Beast re-pairs)"
  mkdir -p "$BEAST_HOME/.openclaw-remote"
  # Beast's Phase 1 OAC bootstrap already wrote a config.json with Beast's deviceId.
  # Don't overwrite that — Philip's is for forensic reference only.
  if [ ! -f "$BEAST_HOME/.openclaw-remote/config.json" ]; then
    cp "$PHILIP_OPENCLAW_REMOTE/config.json" "$BEAST_HOME/.openclaw-remote/"
  else
    cp "$PHILIP_OPENCLAW_REMOTE/config.json" "$BEAST_HOME/.openclaw-remote/config.json.philip-reference"
    log "  (Beast's config.json preserved; Philip's saved as config.json.philip-reference)"
  fi
fi

# Step 8: symlink the migration source for forensic reference.
if [ ! -L "$BEAST_HOME/.openclaw/migration-source" ]; then
  ln -s "$MIGRATION_SOURCE" "$BEAST_HOME/.openclaw/migration-source"
  log "linked ~/.openclaw/migration-source → $MIGRATION_SOURCE"
fi

log "DONE. Run migration/verify.sh next."
