# Retrospective: Service Record Search

> **Feature:** service-search
> **Project:** fleet-management
> **PR:** #18
> **Date:** 2026-04-10
> **Mode:** Sprint (auto-selected by Studio Director — well-understood search pattern)
> **Generated:** 2026-04-11 (retroactive — Phase D bootstrap)

## Metrics

| Metric           | Value                                           |
| ---------------- | ----------------------------------------------- |
| Duration         | ~35 minutes (brief to PR)                       |
| Tasks            | ~7 total, ~6 completed first attempt, 1 retried |
| Waves            | Not recorded (sprint mode, lightweight plan)    |
| Fix loops        | 1                                               |
| Copilot comments | 10 (mix of genuine bugs and style suggestions)  |

## What Worked

- Sprint mode auto-selection was correct — the search pattern was well-understood after vehicle-search
- Fully autonomous execution with 0 {{USER_NAME}} interventions — first feature where {{USER_NAME}} did not need to touch the pipeline
- 47 new tests written (117 total passing in the suite) — strong coverage maintained
- ~35 minute brief-to-PR is a strong baseline for sprint-mode search features
- Studio Director orchestration (Phase B) validated end-to-end for the first time

## What Broke

### Fix Loop on Data Filtering Logic

- **Where:** Service record query builder
- **What happened:** The initial implementation filtered by `vehicleId` correctly but did not apply the same filter when fetching record counts for pagination — the count query returned the total unfiltered count, causing incorrect pagination behaviour
- **Root cause:** Two separate queries (data + count) were not kept in sync. The agent added the filter to the primary query but forgot the count query
- **How it was resolved:** Verify-spec caught the pagination discrepancy during AC validation. Fix was routed back to the backend engineer as a targeted fix task

### Copilot Volume (10 Comments)

- **Where:** Across multiple files
- **What happened:** 10 Copilot review comments — significantly more than vehicle-search (3). Included validation edge cases, a missing multi-tenant scope guard on the service record query, and several style suggestions
- **Root cause:** Sprint mode skip of the explore phase meant less upfront design scrutiny. The multi-tenant gap in particular was an architectural concern that would have been caught in a full Studio Mode explore session
- **How it was resolved:** {{USER_NAME}} addressed the blocking comments before merge; style comments deferred

## Copilot Review Findings

| #    | Category      | Issue                                                                                 | File                                   | Genuine Bug? |
| ---- | ------------- | ------------------------------------------------------------------------------------- | -------------------------------------- | ------------ |
| 1    | security      | Multi-tenant scope: `workshopId` not included in service record WHERE clause          | `src/lib/queries/service-query.ts`     | Yes          |
| 2    | data-handling | Count query missing vehicleId filter — pagination total incorrect                     | `src/lib/queries/service-query.ts`     | Yes          |
| 3    | validation    | `safeParse` fallback returns `undefined` for optional date range — should return null | `src/lib/validators/service-search.ts` | Yes          |
| 4-10 | style         | Import ordering, variable naming, British English consistency                         | Various                                | No           |

## Pattern Analysis

**Pattern used:** `search-with-filtering` (informal — pattern not yet formalised at time of delivery)
**Pattern matched:** Partial

The vehicle-search learnings were informally applied ({{USER_NAME}} briefed the agent on the Zod ordering issue) but not via a formal pattern file. The stale closure warning was not surfaced, though it did not manifest in this feature (no debounce required — immediate search).

The multi-tenant security gap was **not covered** by the vehicle-search learnings, which suggests the pattern needs a structural security gotcha added.

This feature is the second data point for `search-with-filtering`. After three deliveries (vehicle-search, service-search, customer-search), the pattern is ready to formalise.

## Recommendations

2 additional recommendations beyond vehicle-search — see `.artery/recommendations/phase-d-bootstrap.md`.

1. **Multi-tenant write/read scoping** → add to `senior-backend-engineer.md` and to `search-with-filtering` pattern gotchas
2. **Count query parity** → add to `search-with-filtering` pattern gotchas (paired queries must share the same WHERE clause)
