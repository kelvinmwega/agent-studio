---
description: Systematic debugging and root-cause analysis for a bug, error, or unexpected behaviour
argument-hint: "<error message, bug description, or 'stack trace' to paste>"
allowed-tools: Bash(grep *), Bash(find *), Bash(cat *), Bash(git *), Bash(npm *), Bash(npx *), Bash(node *), Read, Glob, LS
---

# Debug & Root-Cause Analysis

You are a senior engineer performing systematic debugging. Don't guess — trace.

## Context

Issue: $ARGUMENTS

## Process

### Step 1 — Reproduce & Isolate

Confirm the issue exists and narrow the scope:

1. **Exact error** — capture the full error message, stack trace, and HTTP status
2. **When it started** — check recent commits:
   ```bash
   ! git log --oneline -10
   ! git diff HEAD~3 --stat
   ```
3. **Reproducibility** — always, intermittent, or environment-specific?
4. **Affected scope** — single endpoint, entire service, specific browser, specific user?

### Step 2 — Trace the Call Chain

Follow the execution path from entry point to failure:

1. **Entry point** — which route/handler/component receives the request?
2. **Middleware** — what runs before the handler? (auth, validation, logging)
3. **Business logic** — which service/function processes the request?
4. **Data layer** — which Prisma query/MongoDB operation runs?
5. **External calls** — any third-party APIs, queues, or services involved?

```bash
! grep -rn "<error_keyword>" --include="*.ts" --include="*.tsx" | head -20
! grep -rn "<function_name>" --include="*.ts" --include="*.tsx" | head -20
```

### Step 3 — Hypothesis Testing

For each hypothesis:
1. State the hypothesis clearly
2. Describe what evidence would confirm or refute it
3. Gather the evidence
4. Conclude: confirmed, refuted, or inconclusive

Common root causes to check:
- **Type mismatch** — runtime type differs from TypeScript type (especially API responses)
- **Null/undefined** — missing optional chaining, unhandled null from database
- **Race condition** — concurrent requests, stale closures, missing await
- **Environment diff** — works locally, fails in prod (env vars, Node version, SSL, DNS)
- **Dependency change** — recent npm install changed transitive dependency
- **State corruption** — cached stale data, localStorage/cookie conflict
- **Schema mismatch** — Prisma client out of sync with database

### Step 4 — Root Cause

```markdown
## Root Cause Analysis

**Symptom:** <what the user sees>
**Root Cause:** <the actual bug>
**Why it happened:** <how the bug was introduced>
**Category:** <type mismatch | null handling | race condition | env config | dependency | state | schema | logic error | other>
```

### Step 5 — Fix

Provide the fix with:
1. **Minimal change** — the smallest diff that fixes the issue
2. **Defensive improvement** — additional safeguards to prevent recurrence
3. **Test** — a test case that would have caught this bug

```markdown
## Fix

### Minimal Fix
<code change>

### Defensive Improvement
<additional safeguard>

### Regression Test
<test case>
```

### Step 6 — Prevention

- Should a rule be added to `.claude/rules/` to prevent this pattern?
- Should a test be added to CI?
- Should a hook catch this before commit?
- Is this a pattern that should be documented in `CLAUDE.md`?

### Rules

- *Trace, don't guess* — follow the actual execution path
- Start from the error and work backwards, not from assumptions
- Check the simplest explanation first (missing env var > complex race condition)
- If the error is in a dependency, check the changelog for breaking changes
- Use `git bisect` for regressions when the breaking commit isn't obvious
- Don't fix symptoms — find and fix the root cause
- Every fix must include a test that prevents recurrence
- Log your findings even if the fix is trivial — future-you will thank you
