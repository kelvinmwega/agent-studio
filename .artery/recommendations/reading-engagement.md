# Recommendations: Reading Engagement

> Generated from retrospective on 2026-04-13
> Review status: ⏳ Pending

## Skill Changes

### Recommendation 1 🔴 Recurring — Add runtime-realism checklist to verify-spec

**Target:** `.claude/skills/workflow/verify-spec.md` (and/or the reviewer agent brief for `tech-lead`)
**Section:** Pass 2 — Code quality checklist
**Change:** Add a sub-section "Runtime realism audit" with these bullets:

- Does any component under review use `IntersectionObserver`, `ResizeObserver`, `MutationObserver`, or animation/transition events? If yes, flag for layout-aware test coverage — mocked-DOM unit tests cannot validate real-browser behaviour.
- Are any unit tests mocking a Web API constructor (`global.IntersectionObserver = vi.fn()` etc.)? If yes, explicitly note what the mock could mask (e.g., "this mock bypasses layout intersection — zero-area targets will appear to intersect in tests but never in real browsers").
- Do sentinel/observer target elements have guaranteed non-zero layout area?
- Does any `useEffect` with a DOM-attaching side effect include all mount-gating state in its deps array (e.g., `isExpanded`, `isOpen`)?

**Rationale:** Reading-engagement shipped with two IntersectionObserver bugs that mocked-IO unit tests could not catch. Verify-spec signed off "ready for PR" on both fix-loop iterations before Copilot found the production-blocking zero-area sentinel (C7). Adding the audit as an explicit checklist forces the reviewer to reason about what the mocks hide.
**Source:** reading-engagement — Copilot C7 (genuine bug), fix-002 (effect-deps bug).

---

### Recommendation 2 🔴 Recurring — Introduce Playwright smoke layer for DOM-runtime components

**Target:** `.claude/skills/workflow/task-breakdown.md` + `docs/features/CLAUDE.md` (project-level testing policy)
**Section:** Testing strategy — when to add which layer
**Change:** Add a decision rule:

> When a task produces a component that depends on `IntersectionObserver`, focus management, scroll position, or real event ordering, the task must include BOTH a vitest unit test (wiring/logic) AND a Playwright smoke test (real-browser behaviour). These are not substitutes.

The smoke layer scope is intentionally minimal: one happy-path scenario per DOM-runtime dependency. Not full feature coverage.

**Rationale:** This is the second retrospective (after `article-search` — keyboard nav / focus trap ACs) where a DOM-runtime class of bug slipped past mocked unit tests. Recurrence promotes this from "nice to have" to "planning rule".
**Source:** reading-engagement (IO sentinel bug), article-search (AC32/AC34).

---

### Recommendation 3 🟡 High-impact — Codify composite-task bundling rule

**Target:** `.claude/skills/workflow/task-breakdown.md`
**Section:** Task sizing
**Change:** Add a bundling heuristic:

> **Bundle two outputs in a single task when all three hold:**
>
> 1. They share a dependency set (same upstream types/helpers).
> 2. They share test mocks and fixtures.
> 3. Their file-write footprints do not overlap with any other same-wave task.
>
> Canonical examples from reading-engagement: `useContinueReading + useStreak` (shared `useEngagement` dep, shared mock), `StreakPill + ContinueReadingSection` (shared `ReadingTimePill`, shared render setup).
>
> **Do not bundle** when outputs belong to different architectural layers (hook + component that uses it — split so the hook is testable in isolation first) or when one output is larger than ~15 ACs on its own.

**Rationale:** 3/3 composite tasks in reading-engagement executed first-attempt. Evidence that bundling saves the per-task context-load cost when the dep graph is already shared. Counter-balances the article-search recommendation to split tasks above 15 ACs.
**Source:** reading-engagement tasks 007, 009, 012 (all `attempts: 1`).

---

### Recommendation 4 🟡 High-impact — "Write the missing test" > "add coverage" as a fix-loop prompt

**Target:** `.claude/skills/workflow/verify-spec.md`
**Section:** How to phrase fix tasks
**Change:** When internal verify finds missing test coverage, phrase the fix task as:

> "Write tests for the three behaviours X, Y, Z introduced by task-N. Write them against the current implementation. If writing the tests forces you to discover behaviour that conflicts with the spec, expand scope to fix the source — note the expansion in the task's `notes` field."

NOT: "Add test coverage for task-N."

**Rationale:** Fix-002 was phrased with concrete behaviours-under-test. Writing those tests surfaced two real source bugs (effect deps, handler ordering). Vague coverage prompts would have produced tautological tests that passed against buggy code.
**Source:** reading-engagement fix-002.

---

## Convention Changes

### Recommendation 5 🟢 Preventive — Single source of truth for app-wide constants

**Target:** `docs/features/CLAUDE.md` (newspulse) — or a project-wide `CONTRIBUTING.md` section
**Section:** Configuration conventions
**Change:** Add:

> Configuration constants with operational meaning (timezone, site URL, feature flags, rate limits) live in exactly one place: `src/config/`. When these values appear in documentation (CLAUDE.md, README, ADRs), the doc must link to the config file rather than restate the value. Prose-doc restatements are the primary source of drift.

Optional follow-up: add a docs-lint CI step that greps for hard-coded constants (timezone IANA strings, known URLs) in markdown files and fails if they appear outside allow-listed examples.

**Rationale:** Timezone drift (Europe/London vs Africa/Nairobi) consumed task-004 and was only caught because {{USER_NAME}} reversed the decision. Silent drift would have landed wrong-timezone streak logic in production.
**Source:** reading-engagement task-004.

---

## Config Changes

None proposed. `maxFixLoops: 2` held this feature (3 rounds total counting Copilot), but the binding constraint was the realism-gap class of issue — raising the loop count wouldn't catch bugs that verify-spec cannot see. Recommendations 1 and 2 address the root cause.

---

## Pattern Candidates Created

- `.artery/patterns/localstorage-migration.json` (draft — promotes to stable on second delivery)
- `.artery/patterns/layout-aware-component-test.json` (draft — promotes to stable on second delivery)
