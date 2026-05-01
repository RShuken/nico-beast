#!/usr/bin/env bash
# Render every *.plist.template under deploy/launchd/ with a fake $HOME,
# plutil -lint each output, assert all six OpenClaw plists exist and
# contain /Users/nicolasaubert (not /Users/Didi).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

FAKE_HOME="$TMPDIR/Users/nicolasaubert"
mkdir -p "$FAKE_HOME/Library/LaunchAgents" "$FAKE_HOME/.openclaw/bin" "$FAKE_HOME/.openclaw/logs" "$FAKE_HOME/.openclaw/scripts" "$FAKE_HOME/.openclaw/workspace/business_crm" "$FAKE_HOME/.openclaw-remote/logs"

EXPECTED_PLISTS=(
  ai.openclaw.gateway.plist
  ai.openclaw.node.plist
  com.openclaw.remote-agent.plist
  ai.openclaw.regen-schema.plist
  ai.openclaw.reply-tracker.plist
  ai.openclaw.stuck-turn-watchdog.plist
)

cd "$REPO_ROOT"

shopt -s nullglob
templates=( deploy/launchd/ai.openclaw.*.plist.template deploy/launchd/com.openclaw.*.plist.template )
shopt -u nullglob

if [ "${#templates[@]}" -eq 0 ]; then
  echo "FAIL: no plist templates found under deploy/launchd/"
  exit 1
fi

for tpl in "${templates[@]}"; do
  out_name=$(basename "$tpl" .template)
  HOME="$FAKE_HOME" envsubst '${HOME}' < "$tpl" > "$FAKE_HOME/Library/LaunchAgents/$out_name"
  plutil -lint "$FAKE_HOME/Library/LaunchAgents/$out_name" >/dev/null
done

# Assert all 6 expected plists rendered
for p in "${EXPECTED_PLISTS[@]}"; do
  if [ ! -f "$FAKE_HOME/Library/LaunchAgents/$p" ]; then
    echo "FAIL: missing rendered plist $p"
    exit 1
  fi
done

# Assert no /Users/Didi survived
bad=$(grep -l "/Users/Didi" "$FAKE_HOME/Library/LaunchAgents/"*.plist 2>/dev/null || true)
if [ -n "$bad" ]; then
  echo "FAIL: plist(s) contain /Users/Didi after render: $bad"
  exit 1
fi

# Assert /Users/nicolasaubert appears
if ! grep -lq "/Users/nicolasaubert" "$FAKE_HOME/Library/LaunchAgents/"*.plist; then
  echo "FAIL: no plist contains /Users/nicolasaubert after render"
  exit 1
fi

echo "PASS: all 6 plists rendered, lint clean, paths correct"
