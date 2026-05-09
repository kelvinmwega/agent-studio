# Retrospective: Clustering Logic Refactor

**Feature:** Rethink, simplify, and optimise NewsPulse article clustering logic
**Project:** NewsPulse
**PR:** #34 (merged)
**Duration:** 2026-04-18T00:24Z → 2026-04-18T01:56Z (~1h 32m wall clock)
**Tasks:** 14 completed across 4 waves + 1 fix loop
**Fix loops:** 1 (Copilot review caught 2 bugs + doc drift)

---

## What Went Well

- **Type-system-first approach.** Wave 1 deliberately broke downstream consumers by updating types and schemas first. TypeScript strict mode then guided every subsequent task — zero runtime type errors reached the PR. This is a proven refactor strategy worth codifying.
- **Index-based identifiers.** Replacing ~70-char URLs with 1-2 char numeric indices cut ~62% of prompt tokens. Gemini response time dropped from 110s+ (original perspective-analysis delivery) to 3-10s. The simplest solution was the correct one.
- **Single-tier clustering prompt.** Removing the event/thematic distinction and article descriptions simplified both the prompt and the code without measurable quality loss. Fewer instructions to the model = faster, more predictable output.
- **Clean task absorption.** Several wave 3-4 tasks were naturally absorbed by adjacent tasks (007 into 008, 010/012/013 into 011, 014 into 008). The plan allowed this — task boundaries were logical rather than rigid.
- **Rapid delivery.** 14 tasks in 92 minutes wall clock. The feature was well-scoped, the design doc was thorough, and wave-based execution kept parallelism high.

## What Caused Friction

### 1. Three model switches before stability

**Timeline:**

1. `gemini-2.5-flash-lite` — timed out at 120s due to internal chain-of-thought thinking
2. `gemini-2.5-flash-lite` with `thinkingBudget: 0` — returned empty/malformed JSON in production builds (worked in isolation)
3. `gemini-2.0-flash` — brief trial, less capable reasoning
4. `gemini-2.5-flash` (full) — stable at 3-10s, correct structured output

**Root cause:** Thinking models (`*-lite` included) have an internal CoT phase that inflates latency unpredictably. The `thinkingBudget: 0` flag is supposed to disable this, but it caused a different failure mode: the model returned empty or malformed JSON when given structured-output constraints (`responseMimeType: 'application/json'` + `responseSchema`). This is an undocumented edge case in the Gemini API.

**Learning:** For simple structured-output tasks (classification, grouping, labelling), use a non-thinking model (`gemini-2.5-flash` full, or `gemini-2.0-flash`). Thinking models add latency without benefit for tasks that don't require multi-step reasoning. Do not attempt to tune thinking models with `thinkingBudget: 0` for structured output — the combination is unreliable.

### 2. Copilot review caught bugs that verification missed

Two real bugs surfaced during Copilot's automated PR review:

**Bug A — Per-source dedup in `clusterArticles.ts`:** When multiple articles from the same source appeared in a cluster, the downstream `Map` keyed by source name would silently overwrite earlier entries. The dedup logic existed but had a code path where Map key collisions weren't handled.

**Bug B — Perspective index validation in `analysePerspectives.ts`:** The `articleIndex` returned by Gemini in the perspective response was not validated against (a) the bounds of the article array, or (b) membership in the cluster's `articleIndices`. An out-of-range or cross-cluster index would produce `undefined` article references.

**Why verification missed these:** The `/workflow:verify-spec` pass checks spec compliance and code quality but relies on static analysis and reading the code. These bugs required reasoning about runtime data flow — specifically, what happens when the Gemini response contains indices that are valid integers but semantically incorrect (duplicate source entries, cross-cluster references). The verify pass doesn't currently model "what bad data could the AI return?"

**Learning:** Add an AI-output adversarial checklist to `/workflow:verify-spec` for any feature that parses LLM responses:

- What happens if the AI returns duplicate keys/values?
- What happens if returned references (indices, IDs, URLs) are valid in format but wrong in context?
- What happens if the AI returns a subset of the expected data (partial response)?
- Are all AI-returned references validated against their source collection?

### 3. Intermittent pre-push test flake

One test in the clustering suite occasionally fails on pre-push but passes on re-run. Suspected non-deterministic timing — possibly related to `AbortController` timeout races in the test harness. **Not root-caused** during this delivery.

**Risk:** This will erode trust in the pre-push hook and encourage `--no-verify` usage. Should be investigated and fixed as a follow-up.

### 4. Doc drift during implementation

DESIGN.md and PLAN.md still referenced `unclustered` field and a 30s timeout well after the code had moved to 60s and removed unclustered entirely. Copilot flagged this during PR review.

**Why it happened:** Docs were written during the explore/plan phase and never updated as implementation decisions evolved (timeout changed from 30s → 60s during the model switch investigation; unclustered removal was an approval-time decision that wasn't backported to the design doc).

**Learning:** Update DESIGN.md decision table when a decision changes during implementation, not at the end. The design doc is a living record of decisions — if a timeout changes from 30s to 60s because of a model switch, that's a decision worth recording when it happens. Batch doc updates at the end risk exactly this kind of drift.

## Key Metrics

| Metric                                   | Before                | After            |
| ---------------------------------------- | --------------------- | ---------------- |
| Clustering prompt size (~160 articles)   | ~24,000 chars         | ~9,500 chars     |
| Clustering response size (~160 articles) | ~12,000 chars         | ~3,000 chars     |
| Token reduction                          | —                     | ~62%             |
| Clustering duration                      | 110s+ (timeout)       | 3-10s            |
| Clustering timeout config                | 120,000ms             | 60,000ms         |
| Model                                    | gemini-2.5-flash-lite | gemini-2.5-flash |
| Unclustered articles in All tab          | ~56 articles          | 0 (by design)    |
| Fix loops                                | —                     | 1                |

## Timeline

| Time (UTC) | Phase    | Activity                                                                        |
| ---------- | -------- | ------------------------------------------------------------------------------- |
| 00:24      | Explore  | Feature brief received, design exploration begins                               |
| 00:39      | Explore  | Design approved (with unclustered removal amendment)                            |
| 00:51      | Plan     | 14-task plan approved across 4 waves                                            |
| 00:55      | Execute  | Wave 1: types, schemas, timeout config (3 tasks)                                |
| 01:00      | Execute  | Wave 2: clusterArticles + analysePerspectives rewrite (2 tasks)                 |
| 01:10      | Execute  | Wave 3: page.tsx, SearchableLayout, PerspectiveView, StoryClusterCard (4 tasks) |
| 01:20      | Execute  | Wave 4: test updates (5 tasks, mostly absorbed)                                 |
| 01:25      | Verify   | Tech Lead spec verification — passed                                            |
| 01:30      | Verify   | Model switch investigation (flash-lite → 2.0-flash → 2.5-flash)                 |
| 01:33      | Fix      | Copilot review: per-source dedup + perspective index validation                 |
| 01:40      | Fix      | Doc drift fixes (DESIGN.md + PLAN.md)                                           |
| 01:50      | PR       | PR #34 created                                                                  |
| 01:56      | Complete | PR merged                                                                       |

## Patterns Considered

**Candidate pattern: `gemini-structured-output`** — a reusable delivery template for features that parse Gemini structured JSON output with Zod validation and graceful degradation. This delivery is the second instance (after perspective-analysis, PR #30) of this pattern. However, the two instances had substantially different scopes (one was a new feature build, this was a refactor of the same feature). Extracting the pattern now, as a candidate.

## Role Boundary Issue

See `/Users/{{USER_HANDLE}}/Documents/projects/{{REPO_HANDLE}}/.artery/recommendations/clustering-refactor.md` for the full write-up on Studio Director role overload.
