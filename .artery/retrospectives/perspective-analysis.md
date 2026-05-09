# Retrospective: Multi-Source Perspective Analysis

**Feature:** Multi-Source Perspective Analysis
**Project:** NewsPulse
**PR:** #30 (merged)
**Duration:** 2026-04-11 → 2026-04-12
**Tasks:** 14 completed across 5 waves + 2 performance fix iterations
**Fix loops:** 0 (verify passed first time; Copilot comments resolved in 2 rounds)

---

## What Went Well

- **Two-phase Gemini pipeline** (cluster → analyse) worked cleanly from the start. Separation of concerns meant we could independently tune each phase.
- **Zod validation** caught malformed AI outputs gracefully — no crashes in production, just degraded clusters.
- **AbortController pattern** for batch timeout prevents token waste when the pipeline is slow.
- **Wave-based execution** with worktrees enabled parallel frontend component work (Wave 3: 4 components simultaneously).
- **Cherry-pick merge-back** handled cleanly for most waves; only Wave 4 needed manual conflict resolution (SearchableLayout refactor).

## What Caused Friction

1. **Model selection for clustering** — gemini-2.5-flash (thinking model) took 110s+ for a simple grouping task. Then gemini-2.0-flash was deprecated for new API keys (404). Final working model: `gemini-2.5-flash-lite`. **Learning:** always validate model availability before committing to it in code.

2. **Prompt tuning for clustering coverage** — strict "same event" clustering left 90% of articles unclustered. Relaxing to a two-tier (event + thematic) approach dropped unclustered from 204 → 56. **Learning:** AI prompt constraints should be designed for the data distribution, not just correctness.

3. **Wave 4 merge conflict** — PA-010 and PA-011 both modified SearchableLayout.tsx with conflicting approaches (one kept children, one removed it). **Learning:** when two tasks touch the same component's interface, they should be in the same wave or one should depend on the other.

4. **Copilot review comments persisted across rounds** — GitHub doesn't auto-resolve inline comments when code changes, so the same 14 comments showed up repeatedly even after 6 were fixed. Required manual checking each round.

## Key Metrics

| Metric                   | Value                           |
| ------------------------ | ------------------------------- |
| Clustering duration      | 12.3s (after model fix)         |
| Analysis duration        | 33.0s (10 clusters)             |
| Clusters produced        | 10                              |
| Unclustered articles     | 56 (~25% of total)              |
| Analysis success rate    | 100% (after sentiment fix)      |
| Total Gemini calls/build | 11 (1 clustering + 10 analysis) |

## Patterns Extracted

- **Two-tier AI prompt pattern**: strict primary criteria + relaxed thematic fallback produces better coverage without sacrificing precision for the best matches.
- **Gemini structured output + Zod validation**: `responseMimeType: 'application/json'` + Zod safeParse + graceful degradation is a reliable pattern for non-deterministic AI outputs.
- **Preprocessing normalisation in Zod**: `z.preprocess` to map variant AI responses to canonical values (e.g. "mixed" → "neutral") prevents unnecessary failures.

## Recommendations

1. **Future feature opportunity**: thematic clustering opens the door to "topic threads" — tracking how a story develops across multiple builds. Worth exploring as a follow-up.
2. **Model registry**: consider a config-driven model registry with fallback chains rather than hardcoded model strings. Would have avoided the 2.0-flash deprecation issue.
3. **Task dependency granularity**: when two tasks modify the same file's public interface, enforce a dependency between them in the plan to avoid merge conflicts.
