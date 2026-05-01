# gog-keyring.md

**Rule:** Set `GOG_KEYRING_PASSWORD` in `~/.zshenv` (NOT `~/.zshrc`) BEFORE the first `gog auth add`. In non-TTY contexts (LaunchAgents, OAC `/exec`, cron) the OAuth completes with Google but token write to keyring fails silently — symptom is "Gmail auth dropped" with no error.

**Why:** gog 0.14's file-keyring requires the password from env at write time. `~/.zshrc` is interactive-only and won't be sourced for a LaunchAgent.

**How to apply:**
- Phase 3 (`install/05-gog-cli.md`) writes a placeholder line to `~/.zshenv`.
- Phase 4 (`apply-migration.sh`) replaces the placeholder with Philip's actual `GOG_KEYRING_PASSWORD` line copied verbatim from Philip's `.zshenv`. This way the existing token store from Philip decrypts on Beast without re-OAuth.

Source: openagent-connect/memory/feedback_gog_keyring_password_required.md
