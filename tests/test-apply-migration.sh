#!/usr/bin/env bash
# test-apply-migration.sh — exercises migration/apply-migration.sh against
# tests/fixtures/fake-philip-snapshot/. Creates a fake $HOME, runs the
# overlay, asserts files end up where philip-snapshot.md says they should.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE="$REPO_ROOT/tests/fixtures/fake-philip-snapshot"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

FAKE_HOME="$TMPDIR/Users/nicolasaubert"
mkdir -p "$FAKE_HOME/.openclaw/workspace" "$FAKE_HOME/.openclaw-remote" "$FAKE_HOME/Library/LaunchAgents" "$FAKE_HOME/migration-archive"

# Pre-stage the migration archive (simulating "tar already extracted")
cp -R "$FIXTURE"/* "$FAKE_HOME/migration-archive/"

# Pre-stage a base openclaw.json from the repo template (Phase 3 would have written this)
cat > "$FAKE_HOME/.openclaw/openclaw.json" <<'EOF'
{
  "agents": {"defaults": {"primary": "openai-codex/gpt-5.5"}},
  "plugins": {"allow": []},
  "channels": {},
  "workspace": {"path": "/Users/nicolasaubert/.openclaw/workspace"},
  "logs": {"path": "/Users/nicolasaubert/.openclaw/logs"}
}
EOF

# Run the script under fake $HOME
HOME="$FAKE_HOME" \
  MIGRATION_SOURCE="$FAKE_HOME/migration-archive" \
  bash "$REPO_ROOT/migration/apply-migration.sh"

# === Assertions ===

# 1. IDENTITY.md was overwritten with the fixture content
if ! grep -q TEST_FIXTURE_IDENTITY "$FAKE_HOME/.openclaw/workspace/IDENTITY.md"; then
  echo "FAIL: IDENTITY.md missing TEST_FIXTURE_IDENTITY sentinel"
  exit 1
fi

# 2. CRM sqlite is present and integrity-ok
if [ ! -f "$FAKE_HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite" ]; then
  echo "FAIL: CRM sqlite not copied"
  exit 1
fi
if [ "$(sqlite3 "$FAKE_HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite" 'PRAGMA integrity_check;')" != "ok" ]; then
  echo "FAIL: CRM integrity_check did not return ok"
  exit 1
fi

# 3. CRM row counts match snapshot-counts.txt
got=$(sqlite3 "$FAKE_HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite" "SELECT count(*) FROM prospect_watchlist;")
if [ "$got" != "65" ]; then
  echo "FAIL: prospect_watchlist count = $got, expected 65"
  exit 1
fi

# 4. openclaw.json had paths translated (/Users/Didi → /Users/nicolasaubert)
if grep -q '/Users/Didi' "$FAKE_HOME/.openclaw/openclaw.json"; then
  echo "FAIL: openclaw.json still contains /Users/Didi"
  exit 1
fi

# 5. openclaw.json kept the Telegram channel from Philip
if ! grep -q 'alex_9000_bot' "$FAKE_HOME/.openclaw/openclaw.json"; then
  echo "FAIL: openclaw.json missing alex_9000_bot channel after merge"
  exit 1
fi

# 6. GOG_KEYRING_PASSWORD copied from Philip's .zshenv
if ! grep -q "philip-test-keyring-password" "$FAKE_HOME/.zshenv"; then
  echo "FAIL: GOG_KEYRING_PASSWORD line not propagated to ~/.zshenv"
  exit 1
fi

# 7. Plists from Philip were NOT copied verbatim into ~/Library/LaunchAgents
# (those are rendered fresh from launchd-templates/ in Phase 5; apply-migration.sh leaves them alone)
if [ -f "$FAKE_HOME/Library/LaunchAgents/ai.openclaw.gateway.plist" ] && \
   grep -q '/Users/Didi' "$FAKE_HOME/Library/LaunchAgents/ai.openclaw.gateway.plist"; then
  echo "FAIL: Philip's gateway plist (with /Users/Didi paths) was copied"
  exit 1
fi

# 8. Idempotency — re-running must not error
HOME="$FAKE_HOME" \
  MIGRATION_SOURCE="$FAKE_HOME/migration-archive" \
  bash "$REPO_ROOT/migration/apply-migration.sh"
echo "  (re-ran apply-migration.sh; idempotent OK)"

echo "PASS: apply-migration smoke test green"
