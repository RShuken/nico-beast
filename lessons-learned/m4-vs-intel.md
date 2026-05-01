# m4-vs-intel.md

What the Intel branch (`flyn-agent` `intel-mac-support`) had to do — and what Beast doesn't.

| Constraint | Intel (Philip) | M4 (Beast) |
|---|---|---|
| RAM | 16 GB hard ceiling | 48 GB; 32 GB headroom |
| CPU | 4-core Intel x86_64 | M4, much faster |
| Local LLM | Banned (would OOM the system) | Allowed (Ollama runs comfortably) |
| Docker Desktop | Right-sized to 2 CPU / 2 GB | Default sizing fine |
| Node | Bundled x86_64 Node 22 | Bundled arm64 Node 22 |
| Graphiti+FalkorDB | Sized minimally for 16 GB total | Can grow to 8–12 GB |
| KG embedder model | Cheap Gemini variant | Same; we don't need to upgrade unless cost demands |
| `install-cli.sh --accept-risk` | Required (Didi was non-admin) | Required (nicolasaubert is admin but we keep user-prefix install for consistency) |

**Decision rule when migrating:** if Philip's setup has a constraint that was explicitly there because of Intel/16GB, Beast can drop the constraint. If the constraint was about the agent identity, the data, or the auth — keep it.
