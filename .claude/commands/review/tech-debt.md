---
description: Analyse a file or module and produce a structured tech debt entry
argument-hint: <file or module path to analyse>
allowed-tools: Bash(git *), Bash(wc *), Bash(grep *), Bash(cat *), Read
---

You are analysing code for technical debt. Produce entries ready to append to `docs/TECH-DEBT.md`.

## Target

File/module: $ARGUMENTS

### Source code

!`cat -- "$ARGUMENTS" 2>/dev/null || echo "File not found: $ARGUMENTS"`

### Recent git history for this file

!`git log --oneline -10 -- "$ARGUMENTS" 2>/dev/null`

### File size

!`wc -l -- "$ARGUMENTS" 2>/dev/null`

## Instructions

Analyse the code and identify technical debt items. For each item, produce an entry in this format:

```markdown
### [TD-XXXX] Short descriptive title

| Field            | Value                                      |
| ---------------- | ------------------------------------------ |
| **Priority**     | 🔴 Critical / 🟠 High / 🟡 Medium / 🟢 Low |
| **Story Points** | 1 / 2 / 3 / 5 / 8 / 13 / 21                |
| **File(s)**      | `path/to/file.ts`                          |
| **Added**        | YYYY-MM-DD                                 |

**What:** Describe the current state — what's wrong or suboptimal.

**Why it matters:** Impact on maintainability, performance, security, or developer experience.

**Recommended fix:** Concrete steps to resolve. Reference patterns from the stack.

**Quick win?** Yes/No — can this be fixed in under 2 hours?
```

## What to look for

- **Type safety gaps**: `any`, `as` casts, missing return types, `@ts-ignore`
- **Missing validation**: user input without Zod schemas, unvalidated API payloads
- **Envelope violations**: API responses not using `{ data, error, meta }`
- **Error handling**: caught-and-swallowed errors, missing error boundaries, generic catch blocks
- **Stale patterns**: callback-based code, `var`, CJS require() in ESM codebase
- **Test gaps**: untested business logic, missing edge case coverage
- **Performance**: N+1 queries, missing DB indices, no MongoDB projection, barrel imports
- **Security**: hardcoded secrets, missing auth checks, raw SQL/NoSQL queries
- **Complexity**: functions >50 lines, files >300 lines, deeply nested logic, God components
- **Dead code**: unused exports, commented-out blocks, unreachable branches
- **Missing abstractions**: copy-pasted logic, repeated patterns that should be utilities
- **Infra debt**: Terraform resources without lifecycle rules, missing CloudWatch alarms

## Rules

- Use Fibonacci story points (1, 2, 3, 5, 8, 13, 21)
- Be specific — "this function does too much" is not helpful; "this 120-line handler mixes validation, business logic, and response formatting" is
- Prioritise by production impact, not code aesthetics
- If the code is clean, say so — don't manufacture debt
- Number entries sequentially (TD-0001, TD-0002, etc.)
