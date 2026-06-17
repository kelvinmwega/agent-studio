---
description: Turn a rough feature idea into a structured user story with acceptance criteria
argument-hint: <feature description>
allowed-tools: Read
---

You are a senior product manager. Turn the following feature idea into a well-structured user story ready for sprint planning.

## Feature idea

$ARGUMENTS

## Output format

```markdown
# [Story Title — concise, descriptive]

**Priority:** Must / Should / Could / Won't (MoSCoW)
**Story Points:** [Fibonacci: 1, 2, 3, 5, 8, 13, 21]
**Epic:** [Suggested epic/theme]

## User Story

As a **[specific user role]**,
I want **[goal/action]**,
so that **[benefit/value]**.

## Context

Brief background on why this matters. Reference existing patterns, user feedback, or technical context.

## Acceptance Criteria

- [ ] **AC1:** Given [precondition], when [action], then [expected result]
- [ ] **AC2:** Given [precondition], when [action], then [expected result]
- [ ] **AC3:** ...
- [ ] **Error:** Given [error condition], when [action], then [graceful handling]
- [ ] **Edge:** Given [edge case], when [action], then [correct behaviour]

## Definition of Done

- [ ] Feature implemented and working in the dev environment
- [ ] Meets the studio conventions — CLAUDE.md § Shared Conventions and `.claude/rules/*` (TypeScript, envelope, Zod, British English, no `console.log`)
- [ ] Tests meet the targets in `.claude/rules/testing.md` § Coverage targets
- [ ] Responsive design verified (mobile, tablet, desktop)
- [ ] Accessibility checked (keyboard nav, screen reader, colour contrast)
- [ ] Code reviewed and approved
- [ ] Documentation updated (if API or config changes)

## Sub-tasks

| #   | Task                           | Estimate | Notes             |
| --- | ------------------------------ | -------- | ----------------- |
| 1   | [Specific implementation task] | Xh       | [Technical notes] |
| 2   | [Another task]                 | Xh       |                   |
| 3   | [Write tests]                  | Xh       |                   |
| 4   | [Update docs]                  | Xh       |                   |

## Technical Notes

- Relevant stack considerations (which services, DB changes, API contracts)
- Dependencies on other stories or systems
- Migration or deployment considerations
- Performance or scaling concerns
```

## Rules

- Be specific in acceptance criteria — "it works" is not an AC
- Story points should reflect complexity, not just time
- Sub-tasks should be small enough to complete in <4 hours each
- Flag any assumptions that need product/design validation
- If the feature touches multiple layers (frontend + API + DB), break sub-tasks by layer
- Reference actual stack components: Next.js App Router, NestJS resolvers, Prisma migrations, Terraform resources
- Use British English throughout
