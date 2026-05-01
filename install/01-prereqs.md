# 01 — Prereqs

## Goal

Get Beast to a state where the rest of the install can proceed: Xcode Command Line Tools, Homebrew (arm64), `age` (for tarball decryption), `jq` (for JSON wrangling).

## Steps

### 1. Xcode Command Line Tools

```bash
xcode-select --install
```

If a popup appears, click *Install*. Wait for completion (~5 min). Verify:

```bash
xcode-select -p
```

Expected: `/Library/Developer/CommandLineTools` (or `/Applications/Xcode.app/...` if full Xcode is installed).

### 2. Homebrew (arm64)

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

After install, add to PATH (the installer prints the exact lines; on M4 it's typically):

```bash
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
eval "$(/opt/homebrew/bin/brew shellenv)"
```

Verify:

```bash
which brew && brew --prefix
```

Expected: `/opt/homebrew/bin/brew` and `/opt/homebrew`.

### 3. age + jq

```bash
brew install age jq
```

Verify:

```bash
which age && age --version && which jq && jq --version
```

Expected: both under `/opt/homebrew/bin/`, age version `≥1.1.x`, jq version `≥1.6`.

## Exit criterion

All three of these run successfully:

```bash
xcode-select -p
brew --prefix
age --version && jq --version
```
