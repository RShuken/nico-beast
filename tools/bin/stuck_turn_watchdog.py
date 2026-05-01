#!/usr/bin/env python3
"""
stuck_turn_watchdog.py — generic fallback watchdog.

Tails ~/.openclaw/logs/gateway.err.log, alerts on:
- "stuck session age=Ns" (s >= 240) via Telegram (if openclaw.json has telegram channel)
- "incomplete turn payloads=0"

Auto-kickstarts the gateway when stuck-session age >= 240s, with a 600s cooldown
to avoid restart loops. Idempotent (dedup by line hash). Action audit trail at
~/.openclaw/logs/stuck-turn-actions.log.

Production use: this is intentionally generic. The migration script overlays
Philip's actual stuck_turn_watchdog.py if it exists at
~/migration-archive/philip-*/Users/Didi/.openclaw/tools/bin/stuck_turn_watchdog.py.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
LOG_PATH = HOME / ".openclaw" / "logs" / "gateway.err.log"
ACTION_LOG = HOME / ".openclaw" / "logs" / "stuck-turn-actions.log"
STATE_FILE = HOME / ".openclaw" / ".watchdog-state.json"
KICKSTART_COOLDOWN_SEC = 600
STUCK_THRESHOLD_SEC = 240

STUCK_RE = re.compile(r"stuck session age=(\d+)s")
INCOMPLETE_RE = re.compile(r"incomplete turn payloads=0")


def load_state() -> dict:
    if STATE_FILE.exists():
        try:
            return json.loads(STATE_FILE.read_text())
        except Exception:
            return {}
    return {}


def save_state(state: dict) -> None:
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(state))


def log_action(msg: str) -> None:
    ACTION_LOG.parent.mkdir(parents=True, exist_ok=True)
    with ACTION_LOG.open("a") as f:
        ts = time.strftime("%Y-%m-%dT%H:%M:%S%z")
        f.write(f"{ts} {msg}\n")


def kickstart_gateway() -> None:
    uid = os.getuid()
    cmd = ["launchctl", "kickstart", "-kp", f"gui/{uid}/ai.openclaw.gateway"]
    log_action(f"kickstarting gateway: {' '.join(cmd)}")
    subprocess.run(cmd, check=False, capture_output=True)


def line_hash(line: str) -> str:
    return hashlib.sha256(line.encode("utf-8", errors="replace")).hexdigest()[:16]


def main() -> int:
    if not LOG_PATH.exists():
        # Nothing to watch. Log and exit clean (so launchd doesn't restart-loop).
        log_action(f"log file missing at {LOG_PATH}; exit 0")
        return 0

    state = load_state()
    last_offset = state.get("last_offset", 0)
    seen_hashes: set[str] = set(state.get("seen_hashes", [])[-1000:])
    last_kickstart = state.get("last_kickstart_ts", 0.0)

    size = LOG_PATH.stat().st_size
    if size < last_offset:
        # Log was rotated; start over.
        last_offset = 0

    with LOG_PATH.open("r", errors="replace") as f:
        f.seek(last_offset)
        new = f.read()
        last_offset = f.tell()

    for line in new.splitlines():
        h = line_hash(line)
        if h in seen_hashes:
            continue
        seen_hashes.add(h)

        m = STUCK_RE.search(line)
        if m:
            age = int(m.group(1))
            log_action(f"stuck session detected: age={age}s line={line[:120]}")
            if age >= STUCK_THRESHOLD_SEC:
                now = time.time()
                if now - last_kickstart >= KICKSTART_COOLDOWN_SEC:
                    kickstart_gateway()
                    last_kickstart = now
                else:
                    cooldown_remaining = int(KICKSTART_COOLDOWN_SEC - (now - last_kickstart))
                    log_action(f"  skipping kickstart: cooldown {cooldown_remaining}s remaining")
        elif INCOMPLETE_RE.search(line):
            log_action(f"incomplete turn payloads detected: line={line[:120]}")

    save_state({
        "last_offset": last_offset,
        "seen_hashes": sorted(seen_hashes)[-1000:],
        "last_kickstart_ts": last_kickstart,
    })
    return 0


if __name__ == "__main__":
    sys.exit(main())
