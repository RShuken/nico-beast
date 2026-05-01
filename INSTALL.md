# INSTALL.md — Philip → Beast Cutover Runbook

> **Audience:** Claude Code, running locally on Beast, with Nicolas at the keyboard. Read this top-to-bottom and execute each phase, asking Nicolas to approve before each numbered step that mutates state.

## Phases (with gates)

```
Phase 0 — Beast prep                    [Nicolas]
Phase 1 — OAC bootstrap                 [Nicolas + Ryan]
Phase 2 — Local Claude Code             [Nicolas]
Phase 3 — Fresh OpenClaw stack          [Claude Code drives, Nicolas approves]
Phase 4 — Migrate Philip's data         [Claude Code drives, Ryan online]   ← STOP if export fails
Phase 5 — Telegram + LaunchAgents       [Claude Code drives, Nicolas approves]
Phase 6 — Cutover gate                  [verify.sh must exit 0]              ← STOP if verify fails
Phase 7 — Philip retire                 [later same day or next day]
```

## Phase 0 — Beast prep (Nicolas, ~10 min)

1. Boot Beast for the first time. Create user `nicolasaubert` (password set during onboarding). Set hostname to `Beast` (System Settings → General → About).
2. Enable Remote Login: System Settings → General → Sharing → Remote Login → on, allow `nicolasaubert`.
3. Install Xcode Command Line Tools: `xcode-select --install`.
4. Install Homebrew (arm64, `/opt/homebrew`).
5. `brew install age jq`.

**Exit criterion:** `which age && which jq` both return paths under `/opt/homebrew/bin/`.

## Phase 1 — OAC bootstrap (Nicolas + Ryan, ~2 min)

Ryan has already generated an OAC token and sent the one-liner. Nicolas pastes:

```bash
curl -fsSL "https://api.openclawinstall.net/connect/<TOKEN>?clientId=nicolas-aubert&clientName=Beast" | sh
```

Ryan verifies via `/exec whoami` on Beast → `nicolasaubert`. Eyes-on confirmed.

**Exit criterion:** Ryan confirms in chat that Beast's deviceId is paired and online.

## Phase 2 — Local Claude Code (Nicolas, ~5 min)

1. Install Claude Code on Beast (Nicolas's own Anthropic account).
2. `git clone <nico-beast-repo-url> ~/nico-beast && cd ~/nico-beast && claude`.
3. First prompt to Claude Code: *"Read INSTALL.md and walk me through it. Ask me before each major step."*

**Exit criterion:** Claude Code is open in `~/nico-beast` and has read this file.

## Phase 3 — Fresh OpenClaw stack on Beast

→ Read and execute, in order:
- `install/00-overview.md` (orientation only — read first, no actions)
- `install/01-prereqs.md`
- `install/02-openclaw-install.md`
- `install/03-claude-code-config.md`
- `install/04-codex-auth.md`
- `install/05-gog-cli.md`

**Exit criterion:** `~/.openclaw/bin/openclaw model run --provider openai-codex --model openai-codex/gpt-5.5 --prompt "say one"` returns a string starting with "one" (case-insensitive).

## Phase 4 — Migrate Philip's data

→ Read `migration/README.md`, then `migration/philip-snapshot.md`, then execute:

1. Generate age key on Beast (`migration/apply-migration.sh` step 1).
2. Pass pubkey to Philip (operator pastes via OAC).
3. Ryan runs `migration/export-from-philip.sh` on Philip via OAC `/exec`. Output: `~/philip-export-2026-05-01.tar.age` on Philip.
4. Nicolas scp's the tarball to Beast: `scp Didi@<philip-lan-ip>:~/philip-export-2026-05-01.tar.age ~/migration-archive/`. (Philip's local username is `Didi` — do NOT change to `nicolasaubert`; that's Beast's username.) Password `nico` (will rotate to SSH-key auth).
5. Drop Beast SSH pubkey into Philip's `~/.ssh/authorized_keys` for subsequent passwordless access.
6. Run `migration/apply-migration.sh ~/migration-archive/philip-export-2026-05-01.tar.age` on Beast.

**Exit criterion:** `migration/apply-migration.sh` exits 0 and `~/migration-archive/philip-2026-05-01/` is populated.

## Phase 5 — Telegram + LaunchAgents

→ Read and execute:
- `install/06-telegram-pairing.md` (verify config; do NOT start polling yet)
- `install/07-launchd-bootstrap.md` (render plists; bootstrap 4 of 6, leave gateway+remote-agent unloaded)

**Exit criterion:** `launchctl print gui/$(id -u) | grep openclaw` shows 4 of 6 services loaded; gateway and remote-agent are staged but not yet loaded.

## Phase 6 — Cutover gate

1. Run `migration/verify.sh` on Beast. **It must exit 0.** If not, see `migration/rollback.md`. Do not proceed.
2. On Philip (via Ryan's OAC `/exec`): bootout all 6 LaunchAgents:
   ```bash
   for label in ai.openclaw.gateway ai.openclaw.node com.openclaw.remote-agent ai.openclaw.regen-schema ai.openclaw.reply-tracker ai.openclaw.stuck-turn-watchdog; do
     launchctl bootout gui/$(id -u)/$label
   done
   ```
   Confirm `pgrep -f openclaw` is empty on Philip.
3. On Beast: `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ai.openclaw.gateway.plist` and the same for `com.openclaw.remote-agent.plist`. Wait 60s.
4. `~/.openclaw/bin/openclaw health` → `OK`.
5. Nicolas sends a Telegram test message to `@alex_9000_bot` from his phone → Beast's gateway echoes back.

**Cutover complete.** Phillip now lives on Beast.

## Phase 7 — Philip retire (later same day or next day)

1. Tar Philip's `~/.openclaw/logs/` and OAC archive to `~/philip-archive-final.tar.age`. Scp to Beast as historical reference.
2. Shut down Philip. Nicolas can repurpose or sell.
3. Ryan revokes Philip's old OAC token and Codex Pro session.
4. Ryan updates `clients/nicolas-aubert.md` in `openagent-connect`, writes the postmortem, adds the memory entry.
