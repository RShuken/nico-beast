#!/usr/bin/env bash
# test-verify-script.sh — exercises migration/verify.sh against a synthetic
# "Beast post-apply" tree. Stubs out subprocess calls (openclaw, gog, curl)
# via PATH shadowing so the test is hermetic.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

FAKE_HOME="$TMPDIR/Users/nicolasaubert"
mkdir -p "$FAKE_HOME/.openclaw/workspace/business_crm/data" \
         "$FAKE_HOME/.openclaw/migration-source" \
         "$FAKE_HOME/Library/LaunchAgents" \
         "$TMPDIR/stub-bin"

# Build a tiny CRM matching expected counts
DB="$FAKE_HOME/.openclaw/workspace/business_crm/data/nicolas_crm.sqlite"
sqlite3 "$DB" <<'SQL'
CREATE TABLE prospect_watchlist (id INTEGER PRIMARY KEY, name TEXT);
CREATE TABLE epsilon_campaign_sends (id INTEGER PRIMARY KEY);
CREATE TABLE suppliers (id INTEGER PRIMARY KEY);
CREATE TABLE clients (id INTEGER PRIMARY KEY);
CREATE TABLE financial_tracking_rules (id INTEGER PRIMARY KEY);
SQL
python3 -c "
import sqlite3
con = sqlite3.connect('$DB')
con.executemany('INSERT INTO prospect_watchlist (name) VALUES (?)', [(f'p{i}',) for i in range(65)])
con.executemany('INSERT INTO epsilon_campaign_sends DEFAULT VALUES', [() for _ in range(124)])
con.executemany('INSERT INTO suppliers DEFAULT VALUES', [() for _ in range(18)])
con.executemany('INSERT INTO clients DEFAULT VALUES', [() for _ in range(42)])
con.executemany('INSERT INTO financial_tracking_rules DEFAULT VALUES', [() for _ in range(7)])
con.commit()
con.close()
"

# Workspace files
for f in IDENTITY SOUL USER MEMORY MEMORY_SUPPLIERS AGENTS HEARTBEAT TOOLS; do
  echo "# $f content" > "$FAKE_HOME/.openclaw/workspace/$f.md"
done

# openclaw.json with Telegram channel
cat > "$FAKE_HOME/.openclaw/openclaw.json" <<'EOF'
{
  "channels": {"telegram": {"bot_username": "alex_9000_bot", "token": "FAKE", "chats": [6929245940]}}
}
EOF

# snapshot-counts.txt at migration-source
cat > "$FAKE_HOME/.openclaw/migration-source/snapshot-counts.txt" <<'EOF'
prospect_watchlist=65
epsilon_campaign_sends=124
suppliers=18
clients=42
financial_tracking_rules=7
EOF

# Plists (4 of 6 expected loaded; here we just need files to lint)
for label in ai.openclaw.gateway ai.openclaw.node com.openclaw.remote-agent ai.openclaw.regen-schema ai.openclaw.reply-tracker ai.openclaw.stuck-turn-watchdog; do
  cat > "$FAKE_HOME/Library/LaunchAgents/$label.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Label</key><string>$label</string></dict></plist>
EOF
done

# Stub openclaw, gog, curl, launchctl, pgrep so verify.sh can run hermetically
cat > "$TMPDIR/stub-bin/openclaw" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *health*) echo "OK"; exit 0 ;;
  *"model run"*) echo "one (test stub)"; exit 0 ;;
  *) echo "stub-openclaw $*"; exit 0 ;;
esac
EOF
chmod +x "$TMPDIR/stub-bin/openclaw"

cat > "$TMPDIR/stub-bin/gog" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *gmail*) echo '{"id":"stub","subject":"test"}'; exit 0 ;;
  *) exit 0 ;;
esac
EOF
chmod +x "$TMPDIR/stub-bin/gog"

cat > "$TMPDIR/stub-bin/curl" <<'EOF'
#!/usr/bin/env bash
# Stub Telegram getMe and getWebhookInfo
if echo "$*" | grep -q getMe; then
  echo '{"ok":true,"result":{"username":"alex_9000_bot"}}'
elif echo "$*" | grep -q getWebhookInfo; then
  echo '{"ok":true,"result":{"url":"","pending_update_count":0}}'
fi
exit 0
EOF
chmod +x "$TMPDIR/stub-bin/curl"

cat > "$TMPDIR/stub-bin/launchctl" <<'EOF'
#!/usr/bin/env bash
# Stub `launchctl print` to claim 4 of 6 services running
if echo "$*" | grep -qE 'gateway|remote-agent'; then
  echo "Could not find service" >&2
  exit 113
fi
echo "state = running"
exit 0
EOF
chmod +x "$TMPDIR/stub-bin/launchctl"

cat > "$TMPDIR/stub-bin/pgrep" <<'EOF'
#!/usr/bin/env bash
# Stub pgrep -f openclaw → claim 1 process
echo "12345"
exit 0
EOF
chmod +x "$TMPDIR/stub-bin/pgrep"

# Symlink openclaw-bin into fake home so verify.sh's $HOME/.openclaw/bin/openclaw resolves
mkdir -p "$FAKE_HOME/.openclaw/bin"
ln -sf "$TMPDIR/stub-bin/openclaw" "$FAKE_HOME/.openclaw/bin/openclaw"

# Run verify.sh under fake $HOME with stubs in PATH
HOME="$FAKE_HOME" PATH="$TMPDIR/stub-bin:$PATH" \
  bash "$REPO_ROOT/migration/verify.sh"

echo "PASS: verify.sh smoke test green"
