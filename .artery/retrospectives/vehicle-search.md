# Retrospective: Vehicle Search

> **Feature:** vehicle-search
> **Project:** fleet-management
> **PR:** #17
> **Date:** 2026-04-09
> **Mode:** Manual (pre-Phase-A orchestration — pipeline run manually by {{USER_NAME}})
> **Generated:** 2026-04-11 (retroactive — Phase D bootstrap)

## Metrics

| Metric           | Value                            |
| ---------------- | -------------------------------- |
| Duration         | ~2h                              |
| Tasks            | 7 total, 7 completed, 0 retried  |
| Waves            | 3                                |
| Fix loops        | 0                                |
| Copilot comments | 3 (all inline, all genuine bugs) |

## What Worked

- Zero fix loops on the first orchestrated delivery — the pipeline held
- 39 tests written and passing at merge — good coverage baseline
- Clear task decomposition across 3 waves kept parallel work conflict-free
- Server Component architecture (RSC reads searchParams, delegates to query builder) was clean and testable
- Extracting the Prisma query builder into `src/lib/` made unit testing straightforward

## What Broke

### Zod Pipeline Ordering Bug

- **Where:** Zod validation schema for search/filter params
- **What happened:** The `customerId` field used `.cuid()` validator followed by `.transform()`. The transform ran on already-validated output. An empty string passed to the transform failed the `.cuid()` check, causing the search to error rather than fall back to "no filter"
- **Root cause:** Agent did not know that `.transform()` runs after validators in Zod's pipeline — the ordering assumption was wrong
- **How it was resolved:** Copilot caught it in review; fix was to reorder the pipeline using `.optional()` before the transform, or to use `.preprocess()` for pre-validation normalisation

### Stale Closure in Debounce Effect

- **Where:** Filter UI component — debounced search input with URL state
- **What happened:** The debounce `setTimeout` callback captured `customerId` from closure at the time the debounce started. If the user changed the customer dropdown before the debounce fired, the URL update used the stale `customerId`
- **Root cause:** Classic JavaScript stale closure — the agent knew debounce patterns but did not account for URL state changing during the delay
- **How it was resolved:** Copilot caught it; fix was to use a ref (`useRef`) to always capture the latest value

### Whitespace Normalisation Gap

- **Where:** Vehicle registration number search
- **What happened:** A registration stored as `"AB12 CDE"` (single space) would not match a search for `"AB12  CDE"` (double space) because the WHERE clause used exact string matching
- **Root cause:** Input was not normalised before the database query — the Prisma `contains` filter is case-insensitive by default but whitespace-sensitive
- **How it was resolved:** Copilot caught it; fix was to normalise whitespace on both the input and (where possible) the stored value

## Copilot Review Findings

| #   | Category       | Issue                                                                                         | File                                   | Genuine Bug? |
| --- | -------------- | --------------------------------------------------------------------------------------------- | -------------------------------------- | ------------ |
| 1   | validation     | Zod `.cuid()` + `.transform()` ordering — empty string fails validation before transform runs | `src/lib/validators/vehicle-search.ts` | Yes          |
| 2   | race-condition | Stale closure in debounce: `customerId` captured at debounce start, not at fire time          | `src/components/VehicleFilters.tsx`    | Yes          |
| 3   | data-handling  | Whitespace normalisation gap — multi-space input doesn't match single-space DB records        | `src/lib/queries/vehicle-query.ts`     | Yes          |

All 3 Copilot comments identified genuine bugs. None were false positives.

## Pattern Analysis

**Pattern used:** None (first delivery of this type — pattern library was empty)
**Pattern matched:** N/A

This feature is the first data point for the `search-with-filtering` pattern. Two further deliveries (service-search, customer-search, both PR #18 and #19) confirmed the pattern is stable enough to extract.

Key pattern elements established:

- Prisma query builder extracted to `src/lib/` for testability
- Zod validation on URL params with safeParse fallback
- Filter UI component with debounced input + URL state
- Server Component integration (RSC reads searchParams)
- Unit tests on query builder (including cross-tenant IDOR guard)

## Recommendations

3 recommendations generated — see `.artery/recommendations/phase-d-bootstrap.md`.

1. **Zod pipeline ordering warning** → add to `execute-task.md` hard rules
2. **Debounce stale closure warning** → add to `senior-frontend-engineer.md`
3. **Whitespace normalisation** → add to `search-with-filtering` pattern gotchas
