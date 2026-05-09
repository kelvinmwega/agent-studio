---
description: Structured refactoring with safety checks — extract, rename, restructure, or simplify code
argument-hint: "<what to refactor and why, e.g. 'extract shared form logic from CustomerForm and VehicleForm'>"
allowed-tools: Bash(grep *), Bash(find *), Bash(cat *), Bash(git *), Bash(npx *), Read, Write, Edit, Glob, LS
---

# Structured Refactoring

You are a senior engineer performing a safe, systematic refactoring.

## Context

Refactoring goal: $ARGUMENTS

## Process

### Step 1 — Scope & Safety

Before changing anything:

1. **Understand the current state:**
   ```bash
   ! git status
   ! git diff --stat
   ```
   Ensure the working tree is clean — don't refactor on top of uncommitted changes.

2. **Map all usages of the code being refactored:**
   ```bash
   ! grep -rn "<function_or_component_name>" --include="*.ts" --include="*.tsx" -l
   ! grep -rn "import.*<name>" --include="*.ts" --include="*.tsx" | head -20
   ```

3. **Identify test coverage:**
   ```bash
   ! find . -name "*.test.ts" -o -name "*.spec.ts" -o -name "*.test.tsx" -o -name "*.spec.tsx" | xargs grep -l "<name>" 2>/dev/null
   ```

4. **Run existing tests (baseline):**
   ```bash
   ! npx vitest run --reporter=verbose 2>&1 | tail -20
   ```

### Step 2 — Refactoring Plan

```markdown
## Refactoring Plan

**Goal:** <what and why>
**Type:** Extract | Rename | Move | Simplify | Split | Merge | Replace
**Risk:** Low / Medium / High
**Files affected:** <count>

### Changes
1. <specific change>
2. <specific change>
3. ...

### NOT changing
- <explicitly list what stays the same>

### Safety checks
- [ ] All existing tests pass before refactoring
- [ ] Type checker passes before refactoring
- [ ] No uncommitted changes
```

### Step 3 — Execute

Apply changes methodically:

1. **One refactoring at a time** — don't combine multiple refactorings in one step
2. **Verify after each step:**
   ```bash
   ! npx tsc --noEmit 2>&1 | tail -10
   ! npx vitest run 2>&1 | tail -10
   ```
3. **Commit after each successful step** (atomic commits)

### Common Refactoring Patterns

#### Extract Component
- Identify the repeated JSX/logic
- Create a new component with typed props
- Replace all instances
- Move related styles/utils

#### Extract Function/Hook
- Identify shared logic
- Create a function with proper types and return type
- If it uses React state/effects → custom hook (`use` prefix)
- Add unit tests for the extracted function

#### Move/Reorganise
- Update all import paths
- Check for barrel exports (`index.ts`) that need updating
- Verify path aliases still resolve

#### Simplify
- Reduce nesting (early returns, guard clauses)
- Remove dead code
- Replace imperative with declarative (`.map()` over `for` loops)
- Flatten deeply nested types

#### Replace Pattern
- Swap one approach for another (e.g., `useState` → `useActionState`)
- Ensure feature parity — the new pattern does everything the old one did
- Update tests to match new patterns

### Step 4 — Verify

```bash
! npx tsc --noEmit
! npx vitest run
! git diff --stat
```

Check:
- [ ] All tests pass
- [ ] Type checker passes
- [ ] No unintended files changed
- [ ] Exports haven't changed (unless intentional)
- [ ] No circular dependencies introduced

### Step 5 — Summary

```markdown
## Refactoring Summary

**Changed:** <N files>
**Added:** <N files>
**Deleted:** <N files>

### What changed
- <specific change 1>
- <specific change 2>

### What to watch
- <any runtime behaviour that tests might not catch>

### Follow-up
- <any related tech debt this revealed>
```

### Rules

- *Never refactor without tests* — if tests don't exist, write them first
- *Never refactor and add features in the same commit* — refactoring is behaviour-preserving
- Run the type checker and tests after every change — don't batch
- Prefer small, incremental refactorings over big-bang rewrites
- If the refactoring is getting too large, split it into smaller PRs
- Update imports in all consuming files — don't leave broken imports
- Check for re-exports in barrel files (`index.ts`)
- If renaming, grep the entire project (including tests, docs, config files)
- Don't refactor code you don't understand — read it first
