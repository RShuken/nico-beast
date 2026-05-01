# install/ — Phase 3 + Phase 5 detail

These docs are read in order by Claude Code on Beast during Phase 3 (fresh OpenClaw stack) and Phase 5 (Telegram + launchd) of `INSTALL.md`.

| File | Phase | What it does | Approx duration |
|---|---|---|---|
| `01-prereqs.md` | 3 | Xcode CLT, Homebrew, age, jq | 5 min (mostly waits) |
| `02-openclaw-install.md` | 3 | arm64 OpenClaw user-prefix install | 10 min |
| `03-claude-code-config.md` | 3 | Claude Code permissions on Beast | 5 min |
| `04-codex-auth.md` | 3 | Fresh OAuth for nicolasaubert78@hotmail.com | 5 min |
| `05-gog-cli.md` | 3 | gog 0.14 + GOG_KEYRING_PASSWORD wiring | 5 min |
| `06-telegram-pairing.md` | 5 | Verify bot config; do not start polling | 5 min |
| `07-launchd-bootstrap.md` | 5 | Render + bootstrap 4 of 6 plists | 10 min |

`openclaw-install.md` (preserved from flyn-agent main) is the upstream installer reference. `02-openclaw-install.md` here is the nicolas-specific wrapper that uses it on M4.
