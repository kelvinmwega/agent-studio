# Memory Providers

> The interface contract for Agent-Studio's memory layer.
> v1 ships a file-system provider. SQLite, Redis, and Postgres are planned.

## Why this exists

Agent-Studio's orchestration engine produces several kinds of artefact during a delivery:

| Artefact | Lifecycle | Today's home |
|----------|-----------|--------------|
| Orchestration **state** (`state-<slug>.json`) | Ephemeral runtime — created at intake, deleted at complete | `.artery/state-<slug>.json` |
| **Plans** (`<slug>.json`) | Created at task-breakdown, kept for the lifetime of the feature | `.artery/plans/<slug>.json` |
| **Patterns** (`<name>.json`) | Long-lived studio IP, learned over many deliveries | `.artery/patterns/<name>.json` |
| **Recommendations** (`<slug>.md`) | Written at retrospective time, kept indefinitely | `.artery/recommendations/<slug>.md` |
| **Retrospectives** (`<slug>.md`) | Written at retrospective time, kept indefinitely | `.artery/retrospectives/<slug>.md` |
| **Feature docs** (DESIGN.md, PLAN.md, decisions/TDR-NNN.md) | Per-feature, in the target project's repo | `docs/features/<slug>/` |
| **Intake docs** (Discovery Brief, Solution Design) | Per-feature, in the target project's repo | `docs/intake/<slug>/` |

Each of these wants a different home in different deployments. **State** is naturally a runtime concern — durable disk is overkill, and a Redis cache or a Postgres row is often a better fit. **Patterns** are studio IP that one team may want to share across projects via a remote DB. **Plans** and **retros** sit naturally in git for review and history. **Feature docs** belong with the code they describe.

The memory provider interface lets you choose — without rewriting agent prompts or workflow skills — which backend each kind of artefact lives in.

## The interface

The interface is exposed as **shell helpers** in [`scripts/lib/memory.sh`](../scripts/lib/memory.sh) and as a **CLI** when the same file is invoked directly. Both surfaces wrap the same underlying provider operations.

### Operations

Four operations and one convenience:

| Operation | Signature | Notes |
|-----------|-----------|-------|
| `get` | `memory_get <namespace> <key>` | Writes the stored value to stdout. Exit 2 if missing. |
| `put` | `memory_put <namespace> <key> [<source>]` | Writes the value. Source is a file path, `-` for stdin, or omitted for stdin. |
| `delete` | `memory_delete <namespace> <key>` | Removes the value. Exit 2 if missing. |
| `list` | `memory_list <namespace> [<prefix>]` | Lists keys (one per line, sorted). Optional prefix filter. |
| `path` | `memory_path <namespace> <key>` | Returns on-disk path (file-system provider) or URI ref (other providers). Useful when an agent needs to be told where a file is. |

### Namespaces

The interface uses **namespaces** rather than free-form keys. Each namespace has its own semantics, file extension, and (for some providers) physical layout.

| Namespace | Key format | Default extension | Maps to (file-system) |
|-----------|------------|-------------------|------------------------|
| `state` | feature slug (`my-feature`) | `.json` | `<root>/state-<key>.json` |
| `plans` | feature slug | `.json` | `<root>/plans/<key>.json` |
| `patterns` | pattern name (kebab-case) | `.json` | `<root>/patterns/<key>.json` |
| `recommendations` | feature slug | `.md` | `<root>/recommendations/<key>.md` |
| `retrospectives` | feature slug | `.md` | `<root>/retrospectives/<key>.md` |
| `features` | feature slug | (directory) | `docs/features/<key>/` |
| `intake` | feature slug | (directory) | `docs/intake/<key>/` |

The `<root>` for the file-system provider is `$AGENT_STUDIO_MEMORY_ROOT` (default: `.artery`).

`features` and `intake` are **directory-based** because they hold multiple files per key (DESIGN.md, PLAN.md, decisions/, retrospectives/). The `get` operation on a directory namespace returns a newline-separated list of files; the `put` operation accepts a source directory and copies its tree.

### Exit codes

| Code | Meaning |
|------|---------|
| `0` | Success |
| `1` | Generic error (bad arguments, IO failure, etc.) |
| `2` | Not found (`get` or `delete` of a missing key) |
| `3` | Backend not implemented |
| `4` | Namespace not allowed |

### Backend selection

The active backend is read from `$MEMORY_BACKEND` (default: `filesystem`). Future backends slot in via the `_memory_dispatch` function in `scripts/lib/memory.sh`, which switches on `MEMORY_BACKEND` and dispatches to provider-specific functions named `_memory_<backend>_<operation>`.

## Adding a new provider

To implement a new provider (e.g., SQLite):

1. **Add the dispatcher branch** in `scripts/lib/memory.sh`'s `_memory_dispatch` function:

   ```bash
   case "${backend}" in
     filesystem) "_memory_fs_${op}" "$@" ;;
     sqlite)     "_memory_sqlite_${op}" "$@" ;;   # <-- add this
     redis|postgres) ... ;;
   esac
   ```

2. **Implement the four operations** as functions named `_memory_<backend>_get`, `_memory_<backend>_put`, `_memory_<backend>_delete`, `_memory_<backend>_list`. Each must respect the exit-code contract above.

3. **Decide the storage layout per namespace.** Some namespaces will map naturally; others may not (e.g., the directory-based `features` namespace doesn't fit a key-value store cleanly — your provider may legitimately raise exit code 4 for that namespace and document the limitation).

4. **Add config keys** to `.env.example` for any connection details your provider needs (URL, credentials, schema, etc.).

5. **Add a service** to `docker-compose.dev.yml` if your provider needs one. Use the existing Redis and Postgres services as references — bind to `127.0.0.1`, expose a healthcheck, and put the service under the `memory` profile.

6. **Document the provider** by adding a row to the table at the top of [`README.md`](../README.md#the-memory-layer) and (if applicable) a section in this doc explaining its layout choices.

7. **Write a retrospective** in `.artery/retrospectives/` capturing what you learned. The framework's quality comes from explicit, written-down lessons.

## File-system provider

The default. Stores artefacts as files under `$AGENT_STUDIO_MEMORY_ROOT` (default: `.artery`).

**Strengths:**
- Zero ops, no daemons, works offline, plays well with git.
- Plans and patterns are git-reviewable as part of the agents repo.
- Diffs and history are free.

**Limitations:**
- Multi-machine workflows need either a shared filesystem or a separate sync mechanism.
- Concurrent writes from parallel orchestrators can race (the engine works around this with file locking, but a real DB is more comfortable).
- Listing very large pattern libraries gets slow at the thousands-of-files level.

## Planned providers

### SQLite

Single-file local DB. Natural fit for `state` (drops the file-locking gymnastics) and `plans` (faster listing). Less natural for `features`/`intake` (directory-based) — those probably stay on the file system even when the rest moves to SQLite.

**Connection:** `MEMORY_SQLITE_PATH` (default: `.artery/agent-studio.db`).

### Redis

Best fit for `state` and `recommendations` — anything that's read often during a run. Patterns can also live in Redis if they're shared across many agents and you want fast lookups.

**Connection:** `MEMORY_REDIS_URL` (e.g., `redis://localhost:6379/0`).

**Dev backend:** `docker compose -f docker-compose.dev.yml up -d redis`.

### Postgres

For shared studio-IP — patterns and retrospectives that multiple teams contribute to. JSONB columns give you the same schemaless flexibility as the file-system layout but with proper concurrency and querying.

**Connection:** `MEMORY_POSTGRES_URL` (e.g., `postgres://agent_studio:agent_studio@localhost:5432/agent_studio`).

**Dev backend:** `docker compose -f docker-compose.dev.yml up -d postgres`.

## Mixing providers (advanced)

The interface technically allows different namespaces to use different backends — e.g., `state` in Redis, `patterns` in Postgres, `plans` in the file system. This isn't supported in the v1 dispatcher (it picks one backend per process), but the contract leaves room for it. If you have a use case for mixed-backend deployment, open an issue and we'll discuss the right shape — likely a per-namespace override env var (`MEMORY_BACKEND_STATE=redis`, `MEMORY_BACKEND_PATTERNS=postgres`, etc.).
