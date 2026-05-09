# Retrospective: Job Cards

> **Feature:** job-cards
> **Project:** fleet-management
> **PR:** #19
> **Date:** 2026-04-10
> **Mode:** Studio (full explore → plan → execute → verify pipeline)
> **Generated:** 2026-04-11 (retroactive — Phase D bootstrap)

## Metrics

| Metric           | Value                                           |
| ---------------- | ----------------------------------------------- |
| Duration         | ~1h                                             |
| Tasks            | 17 total, 16 completed first attempt, 1 retried |
| Waves            | 6                                               |
| Fix loops        | 1                                               |
| Copilot comments | 7 (mix of blocking and warnings)                |
| Lines added      | +4,762 across 25 files                          |

## What Worked

- Studio Mode end-to-end pipeline validated for the first time (Phase C validation)
- Parallel worktree execution worked correctly across 6 waves — no merge conflicts
- 27 unit tests written covering the state machine transitions and Zod validators
- The status state machine design (explicit transition graph, not freeform string) was the right call — prevented invalid state transitions
- Explore phase surfaced the multi-tenant isolation requirement early, which shaped the Prisma WHERE clause design from the start

## What Broke

### JSON.parse in Zod Transform Without Error Handling

- **Where:** Job card data schema — stored JSON fields (notes, metadata)
- **What happened:** A Zod `.transform()` called `JSON.parse()` on a stored string field. If the stored value was malformed JSON (e.g., truncated during a previous write), `JSON.parse` throws, crashing the request with an unhandled exception rather than returning a typed error
- **Root cause:** The agent knew to use Zod for validation but treated `JSON.parse` as safe. It isn't — it throws on invalid input with no way to suppress via Zod alone
- **How it was resolved:** Copilot caught it; fix wraps `JSON.parse` in try/catch inside the transform, returning a fallback value on parse error

### Schema/UI Boundary Mismatch: `.positive()` vs Minimum 0

- **Where:** Mileage field on the job card form
- **What happened:** The Zod schema used `.positive()` which rejects 0 (strictly greater than 0). The form UI allowed entry of 0 (valid for a brand-new vehicle with zero mileage). Submitting 0 failed Zod validation with a confusing error
- **Root cause:** `.positive()` is mathematically correct (positive = > 0) but semantically wrong for this field (non-negative = >= 0). The agent used the first matching Zod method without checking the boundary condition
- **How it was resolved:** Copilot caught it; fix changes to `.min(0)` which correctly allows 0

### Empty String Filter Gap

- **Where:** Job status filter query
- **What happened:** The status filter used `!= null` to check whether a filter value was provided. Empty string (`""`) passes `!= null`, causing an empty-string value to be passed to the Prisma WHERE clause, matching nothing and returning an empty result set instead of all records
- **Root cause:** `!= null` is the wrong guard for optional string filters — `truthy` or explicit `=== undefined` check is needed
- **How it was resolved:** Copilot caught it; fix changes the guard to a truthy check

### Structural Multi-Tenant Gap on Writes

- **Where:** Job card update and delete mutations
- **What happened:** The Prisma `update` and `delete` calls used `where: { id: jobCardId }` without scoping to `workshopId`. An authenticated user from Workshop A could update or delete a job card belonging to Workshop B if they knew the ID
- **Root cause:** The agent added `workshopId` to the read queries (informed by service-search learnings) but missed the write mutations. Read and write paths were handled by different tasks and the write agent did not get the security context
- **How it was resolved:** Copilot caught it; fix changes all write mutations to `where: { id: jobCardId, workshopId }`

## Copilot Review Findings

| #   | Category      | Issue                                                                                      | File                                | Genuine Bug? |
| --- | ------------- | ------------------------------------------------------------------------------------------ | ----------------------------------- | ------------ |
| 1   | data-handling | `JSON.parse` in Zod transform can throw — no error boundary                                | `src/lib/validators/job-card.ts`    | Yes          |
| 2   | validation    | `.positive()` rejects 0 but form allows min=0 for mileage                                  | `src/lib/validators/job-card.ts`    | Yes          |
| 3   | data-handling | Empty string filter: `!= null` is true for empty string                                    | `src/lib/queries/job-card-query.ts` | Yes          |
| 4   | data-handling | Decimal formatting inconsistency — labour cost rendered differently in list vs detail view | `src/components/JobCardDetail.tsx`  | Yes          |
| 5   | security      | Structural multi-tenant gap: write mutations missing `workshopId` scope                    | `src/app/actions/job-card.ts`       | Yes          |
| 6   | style         | `toFixed(2)` called on number that may be undefined                                        | `src/components/JobCardList.tsx`    | Yes          |
| 7   | style         | Missing `aria-label` on status badge                                                       | `src/components/StatusBadge.tsx`    | No           |

5 of 7 comments identified genuine bugs. Comments 6 and 7 were borderline (style vs correctness).

## Pattern Analysis

**Pattern used:** None (first delivery of this type — status state machine pattern not yet formalised)
**Pattern matched:** N/A

This feature establishes the `status-state-machine` pattern. Key elements:

- Explicit transition graph (not freeform string mutation)
- Zod discriminated union for status values
- Prisma enum aligned with Zod schema
- Write mutations always scoped by both `id` and `workshopId`
- JSON.parse in transforms always wrapped in try/catch

The `prisma-crud` pattern is also relevant (17 tasks includes full CRUD), but the state machine concern is the distinctive new element.

## Recommendations

5 recommendations generated — see `.artery/recommendations/phase-d-bootstrap.md`.

1. **JSON.parse in Zod transforms** → add to `execute-task.md` hard rules
2. **`.positive()` vs `.min(0)` boundary** → add to `status-state-machine` pattern gotchas
3. **Multi-tenant writes (not just reads)** → strengthen `senior-backend-engineer.md` — reads AND writes need `workshopId`
4. **Decimal formatting consistency** → add to `status-state-machine` pattern gotchas
5. **Consider `maxParallelTasks: 4`** → config suggestion for studio-mode features with 15+ tasks
