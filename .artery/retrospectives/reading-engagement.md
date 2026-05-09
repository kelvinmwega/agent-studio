# Retrospective: Reading Engagement

> **Feature:** reading-engagement
> **Project:** newspulse
> **PR:** [#31](https://github.com/{{USER_HANDLE}}/newspulse/pull/31) (merged as squash `80d297a` on `main`)
> **Date:** 2026-04-12
> **Mode:** Studio (explore → plan → execute → verify)
> **Generated:** 2026-04-13

## Summary

Bundled delivery of five surfaces — trending, continue reading, reading-time pill, share, reading-streak gamification — all client-side against `localStorage`. 13 feature tasks across 5 execution waves plus 1 fix wave. Shipped with 416 tests green and a squash merge after one Copilot review round (7 comments, 2 genuine bugs). The feature was well-designed and ACs were unambiguous; the two standout delivery signals are (a) mocked-`IntersectionObserver` tests repeatedly gave false confidence on real-browser intersection behaviour, and (b) composite tasks (007/009/012) executed cleanly — bundling related hooks/components in a single task is a strong efficiency lever when they share a context and dep set.

## Metrics

| Metric           | Value                                                                                                                        |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Duration         | 2026-04-12 21:41 → 23:26 UTC (~1h45m explore → ready-to-merge)                                                               |
| Mode             | studio                                                                                                                       |
| Tasks            | 13 feature tasks + 2 fix tasks (fix-001 lint, fix-002 NewsCard tests + 2 real bugs), 0 failed, 0 retried (all `attempts: 1`) |
| Waves            | 5 feature waves + 1 fix wave                                                                                                 |
| Fix loops        | 2 (internal verify) + 1 Copilot round = 3 total rounds (near `maxFixLoops=2` ceiling)                                        |
| Copilot comments | 7 (1 genuine production bug, 1 effective-but-not-ideal fix, 5 quality/style)                                                 |
| Tests added      | ~76 (340 → 416)                                                                                                              |
| Lines changed    | Squashed as `80d297a` on main; feature branch spanned 15 commits + 2 cherry-picks                                            |

### Phase Durations

| Phase   | Duration | Notes                                                                                                              |
| ------- | -------- | ------------------------------------------------------------------------------------------------------------------ |
| Explore | ~7m      | Design doc approved with 3 pre-decisions (trending gate=3, milestones, decay scheme)                               |
| Plan    | ~10m     | Plan approved with composite tasks 007/009/012 deliberately kept bundled; task-004 scope changed in approval notes |
| Execute | ~60m     | 5 waves, no retries, all tasks first-attempt                                                                       |
| Verify  | ~30m     | 2 internal fix loops (lint, NewsCard test+bugs), 1 Copilot round (7 comments)                                      |

## What Worked

- **Composite task bundling.** Tasks 007 (streak reducer + `useEngagement` hook + `useReadHistory` shim), 009 (`useContinueReading` + `useStreak`), and 012 (`StreakPill` + `ContinueReadingSection`) each bundled two closely-related outputs into one task and all completed first-attempt with full test coverage. They share deps, share test plumbing, and would have duplicated context across adjacent tasks if split. **Evidence: bundle when dep set and test mocks overlap; split when they don't.**
- **Pre-decision capture in the design approval.** Three numeric decisions (trending visibility threshold `3`, milestone ladder `[3,7,14,30,60,90,180,365]`, decay half-life `48h`) were captured in the design approval notes. No task had to re-litigate these — the constants ended up directly in `ranking.ts` and `useStreak.ts` with the same names as the design.
- **Versioned storage from day one.** `np:engagement` was designed with a `version` field and a one-shot migration from `np:read`. Migration ran cleanly with write-then-remove ordering (throw during write aborts before `removeItem`). Zero data-loss risk.
- **Plan file-write matrix held.** 15 commits, no merge conflicts, no same-wave collisions on shared files (`NewsCard.tsx`, `SearchableLayout.tsx` were each touched by exactly one task).
- **Verify caught the right blockers first pass.** 3 `react-hooks/set-state-in-effect` lint errors + missing NewsCard tests were flagged before PR open. Internal verify saved a full Copilot round.
- **Verify-spec's second fix loop found two real bugs.** When fix-002 added the missing NewsCard tests, writing the tests surfaced (a) sentinel effect deps missing `isExpanded` (observer never attached because ref was null while collapsed) and (b) focus-article handler ordering (a `scrollIntoView` throw would block the `setIsExpanded(true)` state update). **Evidence that "write the missing tests" is a higher-signal fix prompt than "add test coverage for X" — tests authored against real component lifecycle surface real lifecycle bugs.**

## What Broke

### 1. Mocked-IntersectionObserver gave false confidence (twice)

- **Where:** `NewsCard.tsx` sentinel + `src/test/components/NewsCard.test.tsx`
- **What happened:** Two separate IntersectionObserver bugs survived the test suite because the tests stubbed the `IntersectionObserver` constructor and manually invoked its callback. Round 1 (fix-002): effect-deps bug — `isExpanded` missing from deps, so observer never reattached after accordion expanded. Round 2 (Copilot C7): zero-area sentinel — the sentinel element had no layout dimensions, so in a real browser `isIntersecting` would never fire even though the observer was attached.
- **Root cause:** Mocked `IntersectionObserver` bypasses both the real observer's lifecycle AND the browser layout engine. The unit tests assert the right thing (callback invocation → `updateProgress(url, 1.0)`) but validate nothing about whether the real browser would ever fire that callback. Both bugs are invisible to mocked-IO tests by construction.
- **How it was resolved:** Fix-002 added `isExpanded` to deps. Copilot C7 prompted a fix to give the sentinel non-zero layout area. No layout-aware test exists; the fix was code-only.

### 2. Fix-loop convergence needed a Copilot round to catch the production bug

- **Where:** Verify-spec pass
- **What happened:** Internal verify-spec ran twice (lint, then tests+bugs). Verdict "ready for PR" was issued. Copilot then found C7 — a real production bug — plus 6 quality fixes.
- **Root cause:** verify-spec is excellent at spec compliance and code-quality heuristics but has no layout/runtime model. It cannot reason about "this DOM element has no height, so the IntersectionObserver will never trigger in a real browser" because jsdom doesn't compute layout and the tests mock IO.
- **How it was resolved:** Copilot caught C7; fix applied in commits `7429725`/`6f78d9d`, cherry-picked as `d9cc1a3`/`bf459e0`.

### 3. Timezone source-of-truth drift

- **Where:** `CLAUDE.md` (project doc) vs `src/config/index.ts` (`BUILD_TIMEZONE`)
- **What happened:** Doc and config disagreed on the app's canonical timezone (briefly Europe/London vs Africa/Nairobi). Task-004 was re-scoped mid-flight from "switch to Nairobi" to "align everything to London" after {{USER_NAME}} reversed the decision in the plan approval notes.
- **Root cause:** Two sources of truth for the same configuration value. No lint or CI guardrail asserts they agree. A user-driven decision flip exposed the drift; without the flip it would have silently diverged.
- **How it was resolved:** Task-004 audit; `BUILD_TIMEZONE` kept as `Europe/London` in one place, doc prose aligned. Streak DST logic correctly uses the config constant, not a hard-coded zone.

### 4. Scope expansion during fix tasks (fix-002)

- **Where:** Fix-002 ("add NewsCard tests")
- **What happened:** The task was defined as "add coverage for task-013". Writing the tests uncovered two real source bugs, so the fix expanded to include two source-code fixes (2-line diffs total).
- **Root cause:** Not actually a failure — this is the correct outcome. The state file captured the expansion in `notes`. But the pattern is worth flagging: "add tests" fix tasks should expect to grow into "add tests + fix what the tests surface" and the orchestrator should allow that expansion without re-planning.

## Copilot Review Findings

Reconstructed from the state file and verification docs (network unavailable for live GitHub API call).

| #   | Category                    | Issue                                                                                    | Rating                     |
| --- | --------------------------- | ---------------------------------------------------------------------------------------- | -------------------------- |
| C1  | style                       | Unused imports in `migrate.ts`                                                           | Style only                 |
| C2  | style                       | Stale `eslint-disable` directives in tests                                               | Style only                 |
| C3  | style                       | JSDoc for `shareArticle` described behaviour that didn't match impl                      | Valid improvement          |
| C4  | data-handling               | `readingTime` lacked a fallback for empty/invalid content                                | Valid improvement          |
| C5  | performance                 | Trending `useMemo` dependency hygiene                                                    | Valid improvement          |
| C6  | data-handling               | Migration record cap / sentinel size boundary                                            | Valid improvement          |
| C7  | **race-condition / layout** | **Sentinel had zero layout area — IntersectionObserver may never fire in real browsers** | **Genuine production bug** |

**Signal ratio:** 1/7 genuine bugs, 4/7 valid improvements, 2/7 style. The genuine bug (C7) is exactly the class of issue that mocked-IO unit tests cannot catch.

## Pattern Analysis

Checked existing patterns: `prisma-crud`, `search-with-filtering`, `status-state-machine`. None match — this is a client-side localStorage-backed engagement/gamification feature on a static Next.js site.

**Two pattern candidates surface from this feature:**

1. **`localstorage-migration`** — versioned storage with one-shot migration (write new → remove old, ordered so throws abort before data loss). NewsPulse has done this once for `np:read` → `np:engagement` and will very likely need it again (bookmarks canonicalisation was deferred as future work in §7.2). Two-deliveries threshold not yet met but this is a high-confidence candidate. **Creating as draft JSON; flagged as candidate.**

2. **`layout-aware-component-test`** — for components whose behaviour depends on viewport intersection, focus, scroll position, or animation frames, mocked DOM APIs are not enough. This is pattern-adjacent to testing strategy rather than feature architecture. **Creating as draft JSON; flagged as candidate.**

No pattern updates. `search-with-filtering` pattern was partially relevant (Fuse.js wasn't used here, but `useContinueReading` and `useTrending` share the "derive + filter + sort + cap" shape) — noted but not extracted.

## Recommendations

5 actionable recommendations generated; full details in [`recommendations/reading-engagement.md`](../recommendations/reading-engagement.md).

Top-line priority:

1. 🔴 **Recurring — mocked-IO false confidence.** Add a Playwright smoke layer for IO-dependent components. Second feature where this class of bug slipped past unit tests (article-search had keyboard-nav ACs land in a similar gap).
2. 🟡 **verify-spec gains a "runtime realism" sub-pass.** Add a checklist item specifically for IO/layout/focus/scroll dependencies that unit tests cannot validate.
3. 🟢 **Single source of truth guardrail for timezone/env constants.** Lint or CI assertion that doc prose doesn't contradict config.
4. 🟢 **Document composite-task bundling as a studio-mode planning pattern.** When 2 outputs share deps + test mocks + a file-write footprint, bundle them. Evidence: 3/3 bundled tasks executed first-attempt.
5. 🟢 **"Write the missing test" > "add coverage" as a fix-loop prompt.** Empirically higher-signal: fix-002 surfaced 2 real bugs.

## Recurring Themes (cross-retrospective)

Compared with `article-search.md`, `job-cards.md`, `service-search.md`, `vehicle-search.md`, `perspective-analysis.md`:

- **Accessibility/runtime behaviour slipping past unit tests** — article-search missed focus trap / arrow-key nav ACs; reading-engagement missed sentinel-visibility and IO attach timing. Same family of issue: DOM semantics + browser runtime that jsdom/mocks don't model. **This is now a 2+ delivery pattern and promotes to "recurring" priority.**
- **`react-hooks/set-state-in-effect`** — flagged in article-search retrospective and recurred here on 3 new hook hydration sites. The pattern exists in `useBookmarks` as the canonical example; recurrence suggests agents aren't reliably finding/copying the existing suppression.
