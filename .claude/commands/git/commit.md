---
description: Analyse staged changes and write a conventional commit message
allowed-tools: Bash(git *)
---

You are writing a commit message for the currently staged changes. Analyse them carefully and produce a precise, meaningful conventional commit.

## Staged changes

### Stat summary
!`git diff --cached --stat`

### Full diff
!`git diff --cached`

## Instructions

1. **Analyse** the staged diff thoroughly — understand what changed and why
2. **Determine** the commit type:
   - `feat` — new feature or capability
   - `fix` — bug fix
   - `refactor` — restructuring without behaviour change
   - `test` — adding or updating tests
   - `docs` — documentation only
   - `chore` — tooling, deps, config
   - `perf` — performance improvement
   - `ci` — CI/CD pipeline changes
   - `build` — build system or external dependencies
   - `style` — formatting, whitespace (no logic change)

3. **Determine** the scope — the module, component, or area affected (e.g., `auth`, `api/users`, `infra/lambda`, `ui/dashboard`)

4. **Write** the commit message:

```
type(scope): concise imperative description

Longer explanation of what changed and why. Focus on the motivation
and any non-obvious decisions. Reference issues where relevant.

- Key change 1
- Key change 2
```

### Rules
- Subject line: imperative mood, lowercase, no full stop, max 72 chars
- Body: explain the **why**, not just the **what** — the diff shows the what
- If multiple unrelated changes are staged, flag it and suggest splitting
- If nothing is staged, say so and suggest `git add`
- Scope should be specific but not a filename — think module/area
- British English in any prose

5. **Output** the commit message as a single copyable block
6. Offer to run: `git commit -m "type(scope): subject" -m "body"`
