# Recommendations: Theme Polish

> Generated from retrospective on 2026-04-24
> Review status: Pending

## Skill Changes

### Recommendation 1 — Add always-dark zone interaction-state checklist to verify-spec

**Target:** `.claude/skills/workflow/verify-spec.md` (and/or the `tech-lead` reviewer agent brief)
**Section:** Pass 2 — Code quality checklist
**Priority:** High (3 instances in a single delivery; systematic blind spot)
**Change:** Add a sub-section "Pinned-colour zone audit" with these bullets:

- Does the component contain an always-dark (or always-light) zone where text/icon colours are pinned to fixed values regardless of theme mode? If yes, verify that ALL interaction-state variants are also pinned: `hover:`, `active:`, `focus:`, `focus-visible:`, `group-hover:`.
- Common pattern: rest-state text is correctly pinned (e.g. `text-white`, `text-amber-300`) but hover/active/focus states were migrated to theme-responsive tokens during a refactor. Check every class on every element within the zone.
- Always-dark zones typically occur on image overlays (blurred photograph backgrounds), overlay cards, and PWA install prompts. The zone boundary is the element with the fixed dark background — everything nested inside it is in scope.

**Rationale:** Theme-polish shipped 3 always-dark interaction-state misses that Copilot caught (NewsCard AccordionTrigger, SourcePerspectiveRow hover, SearchResultCard tooltip). All were the same pattern: rest-state correctly pinned, hover/active migrated to semantic tokens. Verify-spec signed off "READY FOR PR" without catching them because the check was implicit, not explicit.
**Source:** theme-polish Copilot findings 3, 4, 5.

---

### Recommendation 2 — Add full-suite test gate for cross-cutting tasks

**Target:** Delivery orchestrator task-completion protocol (and optionally `.husky/pre-push`)
**Priority:** High (recurring — 2nd delivery with this class of gap)
**Change:** When a task modifies a shared contract (hook exports, type interfaces, mock shapes, utility function signatures), the orchestrator should inject a full `npm run test` verification step between task completion and commit acceptance. The lint-staged pre-commit hook (changed-file tests only) is insufficient for cross-cutting changes.

Implementation options (not mutually exclusive):

1. **Orchestrator-side:** Tag tasks that touch shared contracts (hooks, mocks, types) with a `crossCutting: true` flag in the plan. After the sub-agent commits, the orchestrator runs `npm run test` on the worktree before cherry-picking to the feature branch.
2. **Pre-push hook:** Add `npm run test` to `.husky/pre-push` for the feature branch. This catches regressions before they reach remote but runs on every push (may be too slow for rapid iteration).
3. **CI gate:** Already present but runs after push. Acceptable as a safety net but does not prevent the regression from entering the branch history.

Recommended: Option 1 (orchestrator-side, targeted to cross-cutting tasks) as primary, with option 3 as the existing safety net.

**Rationale:** theme-polish tp-018 added `useReducedMotion` imports to 6 components. The 4 test mock files that stub `motion/react` did not export `useReducedMotion`. lint-staged passed (mock files not in changed set). Full-suite `npm run test` caught 39 failures. This is the same family as reading-engagement's fix-001 (lint errors on unchanged files). Two deliveries with the same gap promotes this to "recurring."
**Source:** theme-polish tp-018 + reactive fix `ebf1430`; reading-engagement fix-001.

---

### Recommendation 3 — Codify the finisher-envelope pattern for stalled sub-agents

**Target:** Delivery orchestrator stale-task recovery protocol (skill or internal docs)
**Priority:** Medium
**Change:** Document the recovery envelope structure used when a sub-agent stalls mid-edit:

> **Finisher envelope must include:**
>
> 1. **File-by-file status** — output of `git status` showing which files have uncommitted modifications and which are untouched.
> 2. **Prior agent's last-known thought** — verbatim quote from the stalled agent's last output (e.g. "The fallback articles branch (lines 144-156) still has the unguarded motion.div").
> 3. **Remaining work scope** — explicit list of files/changes still needed, derived from the task's ACs minus completed work.
> 4. **Instruction to preserve** — "All prior modifications in the working tree are correct. Do not revert or re-do them. Complete only the remaining items."

**Rationale:** tp-018's first agent stalled with 4 files correctly edited and 2 untouched. The finisher agent received this envelope and completed cleanly, preserving all prior work. The pattern was improvised; codifying it prevents future orchestrators from having to reinvent the recovery shape.
**Source:** theme-polish tp-018 (attempts: 2, finisher dispatched).

---

### Recommendation 4 — Distinguish semantic vs raw token access in task ACs

**Target:** `.claude/skills/workflow/task-breakdown.md` (task template / AC authoring guidance)
**Priority:** Low (efficiency, not correctness)
**Change:** Add guidance to the AC authoring section:

> When a foundation task registers tokens in `@theme inline`, the plan must document which token tiers are available as compiled Tailwind utilities:
>
> - **Semantic tokens** (e.g. `bg-colour-surface`, `text-colour-accent`) — always available if registered in `@theme inline`.
> - **Raw palette tokens** (e.g. `bg-brass-900`, `from-brass-400`) — only available if explicitly registered in `@theme inline`. If not registered, agents must use the arbitrary CSS-var form: `bg-[var(--brass-900)]`.
>
> Task ACs must use the correct form. Do not write `bg-brass-900` in an AC if the palette is not registered — write `bg-[var(--brass-900)]` or note "register raw palette in @theme inline" as a foundation-task AC.

**Rationale:** theme-polish plan ACs for tp-008, tp-009, tp-011 referenced `bg-brass-900` and `from-brass-400` as compiled utilities. They are not — tp-001 registered only semantic tokens. Agents had to rediscover this at execution time. Not a functional issue, but it wasted discovery cycles and the ACs were technically unachievable as written.
**Source:** theme-polish tp-008 notes ("fell back to arbitrary CSS-var form").

---

## Convention Changes

None proposed beyond the AC authoring guidance in Recommendation 4. The always-dark exception convention exists in the DESIGN.md but needs the interaction-state expansion from Recommendation 1 to be complete.

---

## Config Changes

None proposed. `maxFixLoops: 2` was not tested (only 1 Copilot round needed). `patternCreationThreshold: 2` correctly deferred pattern extraction (see retrospective Pattern Candidacy section).

---

## Pattern Candidates Noted

- `css-token-migration` — deferred per `patternCreationThreshold: 2`. Noted as candidate in retrospective. Key items to carry forward on second delivery: always-dark interaction-state pinning, semantic vs raw token access convention, contrast-audit sequencing, sweep absorption pattern.
