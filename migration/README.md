# migration/ — Philip → Beast data migration

Three scripts and three docs:

| File | Runs on | Purpose |
|---|---|---|
| `philip-snapshot.md` | (doc) | Contract for what's in `philip-export-*.tar.age` |
| `export-from-philip.sh` | Philip | Stop daemons, snapshot CRM, tar, age-encrypt |
| `apply-migration.sh` | Beast | Idempotent overlay of Philip's data onto fresh install |
| `verify.sh` | Beast | Sanity-check battery; exits 0 to gate Phase 6 cutover |
| `rollback.md` | (doc) | What to do if verify.sh fails or Beast misbehaves post-cutover |
| `README.md` | (doc) | This file |

## Sequence

```
[Beast] generate age key → publish pubkey
[Philip] export-from-philip.sh (with BEAST_AGE_PUBKEY env)
                ↓ produces philip-export-2026-05-01.tar.age
[Beast]  scp Philip:~/philip-export-*.tar.age ~/migration-archive/
[Beast]  apply-migration.sh ~/migration-archive/philip-export-2026-05-01.tar.age
[Beast]  verify.sh                                 ← cutover gate
                ↓ exit 0
[Philip] stop all 6 LaunchAgents
[Beast]  bootstrap gateway + remote-agent
[Beast]  health check + Telegram echo test
                ↓ cutover complete
```

## Test before shipping

The repo has hermetic tests for `apply-migration.sh` and `verify.sh`. Before cutover day, run on Ryan's mac:

```bash
cd /path/to/nico-beast
tests/test-render-plists.sh
tests/test-apply-migration.sh
tests/test-verify-script.sh
```

All three must say `PASS`.
