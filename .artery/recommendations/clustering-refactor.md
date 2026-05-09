# Recommendations: Clustering Logic Refactor

**Feature:** clustering-refactor
**Project:** NewsPulse
**PR:** #34
**Date:** 2026-04-18

---

## 1. Role Overload — Studio Director Is Doing Too Much

> **Role overload — Studio Director is doing too much.** Throughout this feature, the Studio Director agent executed work that properly belongs to the Solutions Architect: diagnosing the Gemini model edge case, proposing alternatives (`gemini-2.0-flash` vs `gemini-2.5-flash`), editing DESIGN.md technical decisions, making architectural calls on timeout values, and debugging the `thinkingBudget: 0` failure mode. This conflates orchestration with architecture. The Studio Director should route these decisions to the Solutions Architect rather than absorb them.
>
> **Action item (separate session):** Audit the division of responsibilities between Studio Director and Solutions Architect. Specifically:
>
> - Technical root-cause diagnosis (currently SD) → should be SA
> - Architectural decision edits to DESIGN.md post-exploration (currently SD) → should be SA
> - Alternative evaluation during fix loops (currently SD) → should be SA
> - SD should remain: orchestration, state management, approval gates, delegation, progress reporting
>
> This refactor is deferred to a dedicated session — do not attempt it inline.

**Priority:** High
**Owner:** {{USER_NAME}} (agent definitions audit)
**Scope:** `.claude/agents/studio-director.md` and `.claude/agents/solutions-architect.md`

---

## 2. Add AI-Output Adversarial Checklist to verify-spec

The Tech Lead verification pass missed two bugs that Copilot's automated review caught. Both bugs involved valid-format-but-wrong-context data returned by Gemini (duplicate Map keys from same-source articles, cross-cluster index references).

**Recommendation:** Add an "AI output adversarial" checklist to `/workflow:verify-spec` for any feature that parses LLM responses:

- What happens if the AI returns duplicate keys/values that collide in downstream data structures (Maps, Sets, object keys)?
- What happens if returned references (indices, IDs, URLs) are valid in format but wrong in context (out-of-bounds, cross-entity, stale)?
- What happens if the AI returns a partial response (subset of expected data, missing fields that passed Zod but have semantic gaps)?
- Are all AI-returned references validated against their source collection before use?

**Priority:** Medium
**Owner:** Tech Lead (skill update)
**Scope:** `.claude/commands/workflow/verify-spec.md`

---

## 3. Update DESIGN.md During Implementation, Not After

DESIGN.md and PLAN.md drifted from reality during implementation. The timeout changed from 30s to 60s during the model switch investigation. The `unclustered` removal was an approval-time decision that was never backported.

**Recommendation:** When a design decision changes during execution (model switch, timeout change, schema amendment), the executing agent or Studio Director should update the DESIGN.md decision table in the same commit or wave. Do not batch doc updates to the end — that is when drift is discovered, not prevented.

**Implementation:** Add a step to the Studio Director's fix-loop protocol: "If the fix changes a value recorded in DESIGN.md (model, timeout, schema field), update DESIGN.md in the same commit."

**Priority:** Low
**Owner:** Studio Director agent definition
**Scope:** `.claude/agents/studio-director.md` fix-loop section

---

## 4. Investigate Pre-Push Test Flake

One test in the clustering suite intermittently fails on pre-push. Suspected `AbortController` timeout race in the test harness. Not root-caused during this delivery.

**Risk:** Erodes trust in the pre-push hook. Developers will start using `--no-verify` habitually.

**Recommendation:** Dedicate a focused debugging session to reproduce and fix the flake. Check for:

- Shared `AbortController` state across tests (missing `beforeEach` reset)
- Timer-dependent assertions without `vi.useFakeTimers()`
- Promise races where test teardown runs before async callbacks resolve

**Priority:** Medium
**Owner:** Senior Backend Engineer
**Scope:** `src/test/lib/clusterArticles.test.ts`

---

## 5. Consider a Gemini Model Registry

This is the second delivery (after perspective-analysis, PR #30) where model selection caused friction. The previous delivery hit a `gemini-2.0-flash` deprecation; this one hit a `thinkingBudget: 0` + structured-output incompatibility.

**Recommendation:** Consider a config-driven model registry in `src/config/index.ts` with:

- Primary model per use case (briefing, clustering, analysis)
- Documented rationale for each selection
- A comment noting known incompatibilities (e.g., "flash-lite + thinkingBudget:0 returns malformed JSON with responseSchema")

This is not a fallback chain (that adds runtime complexity for a build-time tool). It is a documentation and single-source-of-truth measure.

**Priority:** Low — nice to have, not blocking
**Owner:** Solutions Architect
**Scope:** `src/config/index.ts`
