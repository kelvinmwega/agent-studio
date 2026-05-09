# Retrospective: Theme Polish

> **Feature:** theme-polish — brass/steampunk UI standardisation
> **Project:** newspulse
> **PR:** [#35](https://github.com/{{USER_HANDLE}}/newspulse/pull/35) (merged via merge commit `562f24c` on `main`)
> **Date:** 2026-04-24
> **Mode:** Studio (explore -> plan -> execute -> verify)
> **Generated:** 2026-04-24

## Summary

First CSS-token-migration delivery in the portfolio: 22 planned tasks + 2 reactive fixes + 1 Copilot fix round across 5 execution waves, standardising the entire NewsPulse component tree onto a brass semantic token system. Execution was fast (~2h wall clock from design approval to PR), clean (zero architectural decisions, zero TDRs), and validated a wave-based token-migration shape (foundation -> primitives -> fan-out component migration -> audits/sweep/docs). The two genuine friction points were (a) interaction-state pinning in always-dark zones — the single biggest class of miss, caught late by Copilot — and (b) a pre-commit hook scope gap where lint-staged's changed-file-only test run missed a 39-test regression introduced by a cross-cutting hook import.

## Metrics

| Metric                  | Value                                                                               |
| ----------------------- | ----------------------------------------------------------------------------------- |
| Duration                | ~2h wall clock (design approval 20:15 UTC -> PR merged 22:24 UTC)                   |
| Mode                    | studio                                                                              |
| Tasks                   | 22 feature tasks + 2 reactive escape-hatch fixes + 1 Copilot fix round (5 findings) |
| Waves                   | 5 feature waves                                                                     |
| Fix loops               | 1 Copilot round (5 findings, all mechanical)                                        |
| Copilot comments        | 5 (0 genuine production bugs, 5 mechanical/consistency)                             |
| Tests                   | 419/419 green (no new tests added; 2 test fixes for mock/assertion alignment)       |
| Lines changed           | +1510 / -783 across 37 files                                                        |
| Commits                 | 25 on feature branch (22 tasks + 2 reactive fixes + 1 Copilot fix)                  |
| Sub-agent retries       | 1 (tp-018 first agent stalled; finisher completed)                                  |
| TDRs generated          | 0                                                                                   |
| Architectural decisions | 0 (all decided at design gate)                                                      |

### Phase Durations

| Phase   | Duration | Notes                                                                                                     |
| ------- | -------- | --------------------------------------------------------------------------------------------------------- |
| Explore | ~19m     | Design doc authored by Solutions Architect, design gate approved with 4 open questions resolved           |
| Plan    | ~27m     | 22 tasks in 5 waves. Tech Lead absorbed 2 design-gap surfaces into existing tasks                         |
| Execute | ~55m     | 5 waves with parallel worktree execution. Wave 3 ran 11 tasks across 4 batches                            |
| Verify  | ~20m     | Tech Lead: READY FOR PR first pass. 1 Copilot round (5 findings). {{USER_NAME}} tested locally, approved, merged |

## What Worked

### 1. Wave-based migration shape is sound and reusable

The execution shape — foundation (token definition + shadcn remap) -> primitives verification -> fan-out component migration -> audits + sweep + docs — executed cleanly. Wave 1 (tp-001) was the single-point-of-failure foundation; every subsequent task depended on it. Waves 2-3 ran in parallel batches. Wave 5 audits (tp-019, tp-020) fed back into the sweep (tp-021). The shape is natural for token migrations and should be codified.

### 2. Hardlink worktree strategy proved itself at scale

Wave 3 ran 11 parallel tasks across 4 batches using `cp -al` hardlinked `node_modules`. ~1s per worktree on APFS versus ~30s for `npm ci`. Over 14 worktrees that is ~7 minutes saved — not dramatic in isolation, but material when agents are running concurrently and every block stalls parallelism. Turbopack accepted hardlinks as regular files, validating the approach.

### 3. Design-gate pre-decisions eliminated mid-execution ambiguity

Four open questions resolved at design gate (shadcn remap strategy, SentimentBadge neutral warming, category badge brass border, focus ring colour) meant zero tasks needed to re-litigate design intent. Every AC referenced concrete token names. The design doc's component-by-component audit (Section 2.2) gave agents precise before/after specifications.

### 4. Always-dark exception zones were mostly handled correctly

The DESIGN.md Section 4.4 documented the always-dark exception pattern (NewsCard image overlay, TrendingCard, SourcePerspectiveRow). Most agents applied it correctly to rest-state text. The issue was interaction states (see "What Surprised Us").

### 5. Escape-hatch routing rules worked as designed

Two reactive fixes (test mock missing `useReducedMotion` export, stale `SentimentBadge` test assertion) were correctly classified as explicit non-triggers — mechanical test corrections where production code was right. The orchestrator applied the escape-hatch without routing to the Tech Lead for a TDR. The discipline to distinguish "is this generative or reactive?" held up across a 25-commit delivery.

### 6. Zero-retry execution (apart from tp-018 stall)

21 of 22 tasks completed on first attempt. The only retry (tp-018) was an agent stall, not a quality failure — the finisher envelope pattern recovered the work cleanly.

## What Surprised Us

### 1. Interaction-state pinning in always-dark zones — the biggest class of miss

**The pattern:** Multiple agents correctly pinned rest-state text colours in always-dark image-overlay zones (e.g. `text-white`, `text-amber-300` on NewsCard) but then migrated hover/active/focus states to theme-responsive tokens. The result: hover states resolved as dark-on-dark in light theme or light-on-light in dark theme.

**Where it manifested:** Copilot caught three instances in the fix round:

1. NewsCard AccordionTrigger — text resolved dark-on-dark in light theme hover
2. SourcePerspectiveRow — hover bg used light brass under light text
3. SearchResultCard tooltip — dark brass on black background

**Why:** The DESIGN.md specified "internal text stays as-is" for the always-dark zone but did not explicitly call out interaction states. Agents interpreted "text stays as-is" as "rest-state text stays as-is" and applied the standard token migration to hover/active variants — a reasonable but incorrect interpretation.

**Severity:** Caught before merge. All five Copilot findings were mechanical fixes in a single commit (`e126fa9`). No production impact.

### 2. Raw palette not in `@theme inline` caused AC mismatch

The plan's ACs for several tasks (tp-008, tp-009, tp-011) referenced utilities like `bg-brass-900` or `from-brass-400` as if they were compiled Tailwind utilities. They are not — tp-001 registered semantic tokens (`--colour-surface`, `--colour-accent`, etc.) in `@theme inline` but not the raw `--brass-*` palette. Agents had to rediscover this at execution time and fell back to the arbitrary CSS-var form (`bg-[var(--brass-900)]`). Not a functional problem, but it cost agents discovery time and the ACs were technically unachievable as written.

### 3. Pre-commit hook scope gap has real bite at scale

lint-staged runs changed-file tests only. tp-018 added `useReducedMotion` imports to 6 component files. The mock files that stub `motion/react` (in 4 separate test files) did not export `useReducedMotion`. The pre-commit hook passed because the mock files were not in the changed set. Full-suite `npm run test` at the verify phase caught the 39-test regression. One reactive fix (`ebf1430`) closed it.

This is the same family of issue as the lint errors in reading-engagement's fix-001 — the pre-commit hook optimises for speed at the expense of cross-cutting coverage.

## What to Change

### 1. Always-dark exception specification must cover every interaction state

Design docs and task ACs for always-dark zones must explicitly list: rest, hover, active, focus, focus-visible. "Text stays as-is" is ambiguous — future guidance should read "all colour classes on elements within the always-dark zone stay pinned, including hover:, active:, focus:, and focus-visible: variants."

### 2. Plan ACs should distinguish semantic vs raw token access

When the token system registers only semantic tokens in `@theme inline`, plan ACs should not reference raw palette utilities (`bg-brass-900`) as if they compile. Either: (a) register the raw palette in `@theme inline` at foundation time, or (b) write ACs that use the arbitrary-value form (`bg-[var(--brass-900)]`). The current ambiguity wastes agent discovery time.

### 3. Add a full-suite test gate after cross-cutting changes

The pre-commit hook (lint-staged, changed-file tests) is correct for incremental commits. But when a task touches a shared contract (hook exports, type interfaces, mock shapes), a full `npm run test` should run before the commit is accepted. Options:

- Pre-push hook running full suite on the feature branch
- CI-side check on push (already present but runs after the commit is on remote)
- Orchestrator injects a full-suite verification step between task completion and commit for tasks flagged as cross-cutting

### 4. Formalise the finisher-envelope pattern

The tp-018 stall recovery worked because the orchestrator told the finisher agent: (a) the exact file-by-file status from `git status`, (b) the prior agent's last-known thought verbatim, and (c) the remaining work scope. This should be documented in the orchestrator's stale-task recovery protocol rather than being improvised.

## Operational Findings

### Finding 1: Hardlink worktree provisioning — validated, formalise

`cp -al` for `node_modules` is the correct strategy on APFS when using Turbopack. Symlinks are rejected; full `npm ci` is 30x slower. The orchestrator discovered this empirically in Wave 2 and applied it consistently from Wave 3 onwards. Formalise in the delivery-orchestrator's worktree-provisioning documentation and consider a helper script.

### Finding 2: Escape-hatch routing discipline held

Two reactive fixes correctly bypassed the TDR flow. The key discriminator ("is the production code right and only tests need alignment, or is the production code wrong?") was applied consistently. No recommendations — the current rules work.

### Finding 3: Copilot review value was "interaction-state completeness"

All 5 Copilot findings were the same class of issue (always-dark interaction states). Zero genuine bugs in the production code logic. Copilot's value for this delivery was narrow but real — it caught the one systematic blind spot that the DESIGN.md left ambiguous. For future token-migration deliveries, this class of issue should be in the verify-spec checklist rather than relying on Copilot to catch it.

### Finding 4: Task absorption worked well at small scope

tp-021 (sweep) absorbed tp-020's contrast failures (badge text contrast). The state file captured this scope expansion cleanly. No planning overhead — the natural "sweep + fix what the sweep finds" shape is efficient for the final wave of a migration.

## Pattern Candidacy

**Candidate:** `css-token-migration`

This was the first CSS token migration in the portfolio. The execution shape is well-defined and reusable:

1. **Foundation wave** — define palette, semantic tokens, shadcn remapping, register in `@theme inline`
2. **Primitives wave** — verify inherited components (shadcn primitives, shared configs)
3. **Fan-out component migration** — parallel tasks per component/group, with always-dark exception zones documented
4. **Audit + sweep + docs wave** — contrast verification (light + dark), remaining ad-hoc class sweep, project doc updates

The `patternCreationThreshold` in `.artery/config.json` is `2` — meaning a second delivery of the same type is needed before formally extracting the pattern JSON. This is a reasonable threshold and I agree with it for this case. The shape is promising but untested outside NewsPulse's specific component tree. A second delivery (e.g. on fleet-management or kiana-creatives) would validate whether the wave structure, exception-zone handling, and contrast-audit sequencing generalise.

**Decision:** Deferred. Noted as a candidate for extraction on the next token-migration delivery. Key items to carry forward into the pattern when created:

- Always-dark exception zones must pin ALL interaction states, not just rest
- Semantic vs raw token access convention must be explicit in the foundation task's ACs
- Contrast audits must run after all component migrations, not in parallel
- Final sweep should absorb contrast-audit failures rather than creating separate fix tasks

## Copilot Review Findings

| #   | Category    | Issue                                                                                   | Rating              |
| --- | ----------- | --------------------------------------------------------------------------------------- | ------------------- |
| 1   | docs        | Stale globals.css audit comment not updated after tp-021 resolution                     | Mechanical          |
| 2   | DRY         | CATEGORY_COLOURS badge classes duplicated across 8 entries — extract BADGE_BASE_CLASSES | Mechanical          |
| 3   | interaction | NewsCard AccordionTrigger hover unpinned in always-dark zone                            | Valid (interaction) |
| 4   | interaction | SourcePerspectiveRow hover bg unpinned in always-dark zone                              | Valid (interaction) |
| 5   | interaction | SearchResultCard tooltip text unpinned in always-dark zone                              | Valid (interaction) |

**Signal ratio:** 0/5 genuine production bugs, 3/5 valid interaction-state completeness fixes, 2/5 mechanical improvements. All 5 fixed in a single commit (`e126fa9`).

## Recommendations

4 actionable recommendations generated; full details in [`recommendations/theme-polish.md`](../recommendations/theme-polish.md).

Top-line priority:

1. **Always-dark zone checklist for verify-spec** — Add interaction-state completeness to the verify-spec's code-quality checklist for components with pinned colour zones.
2. **Full-suite test gate for cross-cutting tasks** — Pre-push or orchestrator-injected full Vitest run when a task modifies shared contracts.
3. **Finisher-envelope documentation** — Codify the stall-recovery pattern in the orchestrator's task-recovery protocol.
4. **Semantic vs raw token AC convention** — Update the task-breakdown skill to distinguish token access levels in ACs.

## Recurring Themes (cross-retrospective)

Compared with `article-search.md`, `reading-engagement.md`, `clustering-refactor.md`, `perspective-analysis.md`:

- **Pre-commit hook scope gap** — reading-engagement's fix-001 had lint errors pass the hook; theme-polish's tp-018 had test regressions pass the hook. Same root cause: lint-staged's changed-file-only scope. This is now a 2-delivery recurrence and should be addressed structurally (recommendation 2).
- **Verify-spec blind spots for systematic interaction-state completeness** — Not the same family as the runtime-realism gap (IO/layout) from reading-engagement, but related: verify-spec reasons about individual components but does not systematically check whether a design-level rule (e.g. "always-dark zone") has been applied to every state variant across every component in the zone. A targeted checklist item (recommendation 1) is the right fix.
- **Copilot catching systematic blind spots, not isolated bugs** — In clustering-refactor, Copilot caught AI-output validation gaps (a systematic class). Here, Copilot caught always-dark interaction pinning (a systematic class). Copilot's highest value is not finding isolated logic bugs — it is catching patterns the design/plan left under-specified.
