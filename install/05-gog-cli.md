# 05 — gog CLI (Google Workspace OAuth)

## Goal

Install gog 0.14 on Beast and prepare the keyring environment so that when Phase 4 copies Philip's gog token store onto Beast, the tokens decrypt cleanly without re-OAuth.

> **READ FIRST:** `lessons-learned/gog-keyring.md` — gog 0.14 file-keyring requires `GOG_KEYRING_PASSWORD` set in the environment **before** any gog command runs in a non-TTY context. Phase 4 inherits this; if it's missing, Gmail/Calendar/Drive auth silently drops and you have to re-OAuth all three.

## Steps

### 1. Install gog 0.14

```bash
curl -fsSL https://gog.dev/install.sh | bash -s -- --version 0.14
```

(If the URL is wrong on the day, ask Ryan for the correct install command. Pin to 0.14 — newer versions may have keyring changes that break Philip's tokens.)

### 2. Verify

```bash
which gog && gog --version
```

Expected: `0.14.x`.

### 3. Set GOG_KEYRING_PASSWORD in ~/.zshenv (NOT ~/.zshrc)

`~/.zshenv` is sourced for both interactive and non-interactive shells (cron, LaunchAgents, OAC `/exec`). `~/.zshrc` is interactive-only and won't help when LaunchAgents call gog.

The password from Philip's keyring is stored in Philip's `~/.zshenv`. The migration tarball includes that file. Phase 4 will copy it. For now, write a placeholder so subsequent steps don't fail:

```bash
cat >> ~/.zshenv <<'EOF'
# Set by 05-gog-cli; replaced by migration in Phase 4 with Philip's actual password
export GOG_KEYRING_PASSWORD="placeholder-replaced-in-phase-4"
EOF
exec zsh
```

### 4. Do NOT run `gog auth add` yet

If you `gog auth add gmail` now, gog creates a fresh keyring with the placeholder password. Phase 4 will overwrite that with Philip's actual keyring (decrypted with Philip's actual password from Philip's `~/.zshenv`). Doing it twice is fine but pointless. Skip.

## Exit criterion

`gog --version` returns 0.14.x. `~/.zshenv` contains a `GOG_KEYRING_PASSWORD` line (placeholder for now).
