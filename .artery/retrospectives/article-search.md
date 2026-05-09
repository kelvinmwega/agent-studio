# Retrospective: Article Search & Discovery

> **Feature:** article-search
> **Project:** newspulse
> **PR:** #28
> **Date:** 2026-04-11
> **Mode:** Studio (explore -> plan -> execute -> verify pipeline)
> **Generated:** 2026-04-11

## Summary

Delivered a full client-side article search feature for NewsPulse (Fuse.js fuzzy search, category filtering, keyboard shortcuts, recent searches, accessibility) across 11 planned tasks in 4 waves plus a 5th fix wave. The feature shipped with 56 passing tests and clean TypeScript. The key delivery incident was total worktree delegation failure — all Wave 1 sub-agents could not access worktree file paths, forcing the orchestrator to execute every task directly rather than delegating.

## Metrics

| Metric                    | Value                                                                                        |
| ------------------------- | -------------------------------------------------------------------------------------------- |
| Tasks                     | 11 planned, 11 completed, 2 fixes (fix-001/002)                                              |
| Waves                     | 4 planned, 5 executed (including fix wave)                                                   |
| Fix loops                 | 1 (within max of 2)                                                                          |
| Spec gaps found in verify | 2 (AC32: focus trap, AC34: arrow-key nav)                                                    |
| Tests                     | 56 passing                                                                                   |
| Copilot review comments   | 4 (timerRef type, preventDefault guard, filter badge positioning, conditional aria-controls) |
| Duration                  | Single session                                                                               |
| Pattern match             | Partial (`search-with-filtering`) — only debounce gotcha applicable                          |

## What Went Well

- **Design quality was high.** 36 acceptance criteria, 14 edge cases, 6 risks documented upfront. The design doc made planning and verification mechanical rather than interpretive.
- **Plan-to-execution fidelity.** All 11 tasks completed as specified. The file-write matrix prevented any merge conflicts. Zero same-wave file collisions.
- **Pattern reuse paid off.** The `search-with-filtering` pattern's debounce stale-closure gotcha was explicitly carried into task-004's notes. The agent got debounce right on the first pass — contrast with vehicle-search where Copilot caught this bug.
- **Verify phase caught real gaps.** Two accessibility ACs (focus trap, arrow-key navigation) were missing from the implementation. The spec-compliance pass found them before the PR was opened.
- **Test coverage was thorough.** 56 tests across 3 test files covering hooks and utilities. The fuzzy matching test threshold bug ("tecnology" too far from "technology" at 0.4 threshold) was caught and fixed during execution.
- **Fuse.js was the right choice.** 7kB gzipped, zero-dependency, match indices for highlighting, initialises in <5ms for 160 articles. The design doc's library evaluation was validated.
- **Copilot review was clean.** 4 comments, all minor quality issues (type narrowing, conditional ARIA, positioning). No architectural or logic bugs found — the verify phase had already caught the substantive issues.

## What Didn't Go Well

- **Worktree delegation completely failed.** All Wave 1 sub-agents encountered Read/Bash permission errors when accessing worktree file paths. The orchestrator had to fall back to sequential direct execution for all 13 tasks (11 + 2 fixes). This eliminated all planned parallelism.
- **Two accessibility ACs were missed in implementation.** AC32 (focus trap) and AC34 (arrow-key navigation) were specified in the plan's task-007 acceptance criteria but not implemented. The agent either overlooked them or deprioritised them within the large SearchOverlay component.
- **Fuse.js v7 TypeScript import was wrong.** The agent initially used `Fuse.IFuseOptions` (v6 namespace pattern) instead of standalone `IFuseOptions` (v7 ESM export). This is a version-specific API surface change that the agent's training data did not cover.
- **ESLint `react-hooks/set-state-in-effect` violation.** Reset logic was placed inside a `useEffect` cleanup function rather than in the `handleClose` callback. The linter caught it, but the agent should have known this pattern.
- **Test assertion for localStorage `clearSearches` was wrong.** The test expected localStorage to be empty after `clearSearches`, but the persist effect writes `[]` back immediately. The test had to be updated to match the actual (correct) behaviour.

## Root Causes

- **Worktree failure: permission/path resolution issue in sub-agent sandbox.** Sub-agents spawned via the orchestrator could not resolve or access paths outside the primary working directory. This is an infrastructure limitation, not a planning or execution error. The worktree strategy was sound; the tooling did not support it.
- **Missed accessibility ACs: task-007 was too large.** With 24 acceptance criteria, task-007 (SearchOverlay) was the densest task in the plan. The agent likely hit context or attention limits and dropped the two least-visible ACs (focus trap and arrow-key nav are not visually testable — they require keyboard interaction). The complexity rating of "L" was correct but insufficient mitigation for the density.
- **Fuse.js import error: stale API knowledge.** Fuse.js v7 changed from namespace exports (`Fuse.IFuseOptions`) to standalone ESM exports (`IFuseOptions`). The agent's training data likely included v6 examples. This is a recurring class of error: version-specific API surface changes for popular libraries.
- **ESLint violation: rule-specific knowledge gap.** The `react-hooks/set-state-in-effect` rule is relatively new and restrictive. The agent's pattern of "reset state in useEffect cleanup" is common in older React code but flagged by modern linters.

## Actionable Recommendations

1. **Split large overlay/modal tasks.** Task-007 had 24 ACs and was the only "L" complexity task. For future features with modal/overlay components, split into: (a) layout and core interactions, (b) state management and data flow, (c) accessibility and keyboard navigation. This makes each sub-task reviewable and reduces the risk of dropped ACs.

2. **Add an accessibility-specific verification pass.** The current verify phase checks spec compliance line-by-line but accessibility ACs (focus trap, keyboard nav, ARIA attributes) are easy to mark as "present" when only the attributes exist but the behaviour is missing. Add a dedicated a11y sub-pass that specifically tests keyboard-only interaction flows.

3. **Investigate and fix worktree delegation.** This is the highest-impact infrastructure issue. All planned parallelism was lost. Root-cause the Read/Bash permission errors in sub-agent worktree access. Likely causes: sandbox path restrictions, worktree creation timing, or file path resolution in the agent harness.

4. **Add library version checks to execute-task.** Before using any third-party API, the executing agent should verify the installed version (`npm ls <package>`) and grep for the specific import pattern in the project or in the library's type definitions. This would have caught the Fuse.js v7 import issue before the TypeScript error.

5. **Carry forward the "large task threshold" as a planning rule.** Any task with >15 acceptance criteria should be split. This can be enforced in the `workflow:task-breakdown` skill as a hard check.

## Pattern Candidates

**Client-side search overlay** — this is the first delivery of this pattern type (client-side Fuse.js search in a static Next.js site). Per the minimum 2 deliveries rule, this is noted as a candidate, not extracted.

Key elements to capture if a second delivery occurs:

- Fuse.js configuration (weighted keys, threshold, includeMatches for highlighting)
- Search overlay component structure (input, filters, sort toggle, results, recent searches)
- `useSearch` hook pattern (useMemo for Fuse instance, useRef for debounce timer, post-search category filtering)
- `useRecentSearches` localStorage hook (np: prefix key, max entries, dedup, FIFO eviction)
- `highlightMatches` utility (merge overlapping Fuse.js indices, React elements not dangerouslySetInnerHTML)
- Body scroll lock pattern (overflow: hidden on both html and body)
- Focus trap and arrow-key navigation for overlay components
- Integration pattern for Server Component pages (thin client wrapper holding isOpen state)

**Gotchas to carry forward:**

- Fuse.js v7 uses standalone ESM exports, not namespace exports
- `react-hooks/set-state-in-effect` — reset state in callbacks, not useEffect cleanup
- Test assertions for localStorage hooks must account for persist effects writing back immediately
- Fuzzy matching test thresholds: "tecnology" is too far from "technology" at threshold 0.4; use closer typos like "vacine"/"vaccine"

## Copilot Review Findings

| #   | Category | Issue                                  | Genuine Bug? |
| --- | -------- | -------------------------------------- | ------------ |
| 1   | types    | timerRef type should be narrower       | No (quality) |
| 2   | a11y     | preventDefault guard on Cmd+K          | No (quality) |
| 3   | styling  | Filter badge positioning inconsistency | No (quality) |
| 4   | a11y     | Conditional aria-controls attribute    | No (quality) |

All 4 comments were quality improvements, not functional bugs. The verify phase had already caught the substantive issues (AC32, AC34).
