---
description: Analyse a file or module and produce structured tech debt entries
agent: tech-lead
---

You are analysing code for technical debt. Review the file or module referenced in the chat and produce entries ready to append to `docs/TECH-DEBT.md`.

Use the codebase tool to read the target file and terminal for `git log` history.

## Output format per item

```markdown
### [TD-XXXX] Short descriptive title

| Field            | Value                                      |
| ---------------- | ------------------------------------------ |
| **Priority**     | 🔴 Critical / 🟠 High / 🟡 Medium / 🟢 Low |
| **Story Points** | 1 / 2 / 3 / 5 / 8 / 13 / 21                |
| **File(s)**      | `path/to/file.ts`                          |
| **Added**        | YYYY-MM-DD                                 |

**What:** Current state — what's wrong or suboptimal.

**Why it matters:** Impact on maintainability, performance, security, or DX.

**Recommended fix:** Concrete steps referencing stack patterns.

**Quick win?** Yes/No — fixable in under 2 hours?
```

## What to look for

- **Type safety:** `any`, `as` casts, `@ts-ignore`, missing return types
- **Missing validation:** inputs without Zod schemas
- **Envelope violations:** API responses not using `{ data, error, meta }`
- **Error handling:** caught-and-swallowed, generic catches, missing error boundaries
- **Performance:** N+1 queries, no MongoDB projection, barrel imports, heavy Lambda imports
- **Security:** hardcoded secrets, missing auth, raw queries
- **Complexity:** functions >50 lines, files >300 lines, God components
- **Dead code:** unused exports, commented blocks, unreachable branches
- **Infra:** Terraform without lifecycle rules, missing CloudWatch alarms

Use Fibonacci story points. Prioritise by production impact. If the code is clean, say so.
