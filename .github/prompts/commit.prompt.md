---
description: Analyse staged changes and write a conventional commit message
agent: agent
---

You are writing a commit message for staged changes. Use the terminal to run:

1. `git diff --cached --stat` — summary of what's staged
2. `git diff --cached` — full diff

Then write a conventional commit message:

```
type(scope): concise imperative description (max 72 chars)

Explain what changed and why. The diff shows the what — focus on
the motivation and any non-obvious decisions.

- Key change 1
- Key change 2
```

## Commit types

- `feat` — new feature
- `fix` — bug fix
- `refactor` — restructuring, no behaviour change
- `test` — adding/updating tests
- `docs` — documentation
- `chore` — tooling, deps, config
- `perf` — performance improvement
- `ci` — CI/CD changes
- `build` — build system or dependencies

## Rules

- Scope = module or area (e.g., `auth`, `api/users`, `ui/dashboard`), not a filename
- Subject: imperative mood, lowercase, no full stop
- Body: explain the **why**, not just the what
- If multiple unrelated changes are staged, flag it and suggest splitting
- British English in any prose
- Output as a single copyable block
