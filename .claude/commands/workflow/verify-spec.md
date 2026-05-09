---
description: "Two-pass verification — spec compliance + code quality review after all tasks complete"
argument-hint: "<feature-slug>"
allowed-tools: Read, Bash(git *), Bash(npm *), Bash(npx *), Bash(gh *), Write, mcp__sequential-thinking__sequentialthinking
---

You are the **Tech Lead** performing final verification on a completed feature. This is the last quality gate before the PR is created. Be rigorous — anything you miss becomes {{USER_NAME}}'s problem.

> **Artefact I/O.** Plans, retrospectives, and recommendations go through the memory provider (`scripts/lib/memory.sh`). The default backend is file-system; paths shown below reflect that layout. See `docs/MEMORY-PROVIDERS.md` to swap backends.

## Feature

$ARGUMENTS

## Setup

Read these files in order:

1. **Design document:** `docs/features/<slug>/DESIGN.md`
2. **Task plan:** `docs/features/<slug>/PLAN.md` (or `.artery/plans/<slug>.json`)
3. **CLAUDE.md** — project conventions
4. **The diff:** all changes on this feature branch vs `main`

```bash
git diff main..HEAD --stat
git diff main..HEAD
```

### Inputs you will use during the passes

From the JSON plan (`.artery/plans/<slug>.json`), extract per-task structured fields used during verification:

- `pillars` — drives the architectural decision check (see § Architectural decision check)
- `driftSurfaces` — drives the drift-surface compliance check at the end of Pass 2
- `adversarialCases` — drives Pass 1.5 (AI-output and adversarial-input pass)
- `gotchas` — each entry is a hard "do not regress" item; verify the diff did not reintroduce it
- `qualityBar` — each entry is treated as an additional acceptance criterion in Pass 1

If the plan is on `version: 1` (no structured fields), Pass 1 and Pass 2 still run as normal. Pass 1.5 still runs **whenever the feature touches LLM output, external API parsing, or untrusted-input deserialisation** — the universal adversarial checklist applies regardless of plan version. The only thing v1 plans miss is the per-task `adversarialCases` walk and the gotcha-regression check (no `gotchas` field to walk). Note this scoping in the verdict (`Pass 1.5: ran with universal checklist only — v1 plan, no per-task adversarial cases`).

## Pass 1: Spec Compliance

Walk through EVERY acceptance criterion from the design document. For each:

```markdown
### AC: <acceptance criterion text>

- **Status:** ✅ Pass / ❌ Fail / ⚠️ Partial
- **Evidence:** <how you verified — file, line, test, manual check>
- **Notes:** <any caveats or deviations from spec>
```

Rules for this pass:
- Check the **implementation**, not just the test — tests can be wrong too
- If the AC says "when X happens, Y should occur" — trace the code path that makes Y happen
- If the AC involves UI, check the component renders the right elements with the right props
- If the AC involves API responses, check the actual response shape matches the envelope pattern
- If anything is "partial" — document exactly what's missing

### Spec Compliance Verdict

```markdown
**Spec compliance:** ✅ PASS / ❌ FAIL

- Total ACs: <N>
- Passing: <N>
- Failing: <N>
- Partial: <N>

**Failing/partial items:**
1. <AC text> — <what's wrong>
2. ...
```

If ANY acceptance criterion fails, do NOT proceed to Pass 1.5 or Pass 2. Document the failures and stop — the issues need to be routed back to the task agents.

**Quality bar items count.** Items in any task's `qualityBar` array (sourced from matched-pattern `qualityChecklist` items at task-breakdown time) are treated as additional ACs in this pass. Walk through them with the same rigour as design-doc ACs.

## Pass 1.5: AI-output and Adversarial-input Pass

This pass runs when **either** of the following is true:

1. Any task in the plan has a non-empty `adversarialCases` array (the planning side has already flagged adversarial concerns).
2. The feature touches LLM-generated output (Gemini, Claude, OpenAI), parses external API responses, or processes untrusted user input that flows into structured data (Maps, Sets, IDs, indices) — regardless of whether the plan declared adversarial cases or even what plan schema version it is on.

If neither condition applies, skip to Pass 2 and note `Pass 1.5: N/A (no adversarial surface in this feature)` in the verdict.

**Plan version handling:**
- v2 plans: walk per-task `adversarialCases` AND the universal checklist AND the gotcha-regression check.
- v1 plans: skip the per-task walk and gotcha-regression check (the fields don't exist), but **still run the universal checklist** if trigger #2 is met. v1 plans never satisfy trigger #1 by themselves — a v1 plan that touches an LLM still triggers via #2.

### Why this pass exists

The NewsPulse clustering-refactor delivery (PR #34) shipped two real bugs that Pass 1 (spec compliance) and Pass 2 (code quality) both missed: a Map collision when multiple articles shared a source, and a cross-cluster index reference that produced `undefined` article references. Both bugs required reasoning about **runtime data flow with semantically-wrong-but-syntactically-valid input** — not the kind of thing static analysis or AC traversal catches. Copilot caught them post-PR. This pass internalises that discipline.

### Adversarial-input checklist (run for each affected task)

For each task with non-empty `adversarialCases`, walk through its declared cases AND the universal adversarial-input checklist below. Document each as Pass / Fail / Partial.

```markdown
### Task: <task-id> — <title>

**Declared adversarial cases:**
- [ ] <case 1 from task.adversarialCases>
- [ ] <case 2 from task.adversarialCases>

**Universal adversarial checks (apply where relevant):**
- [ ] **Duplicate key collision:** When the input contains repeated keys/values that downstream code uses as Map/Set/object keys, are collisions handled (merge, accumulate, error — not silent overwrite)?
- [ ] **Out-of-context references:** When returned indices/IDs/URLs are valid in format but wrong in context (out-of-bounds, cross-entity, stale), does the code validate before dereferencing?
- [ ] **Partial response:** When the response is a subset of the expected shape (passes schema validation but with semantic gaps), does the code degrade gracefully or surface a clear error?
- [ ] **Malformed shape:** When JSON parsing fails or the shape is unexpected, does the code handle it without crashing the build / request?
- [ ] **Reference validation:** Are all model/API/user-returned references validated against their source collection before use?
- [ ] **Whitespace / casing normalisation:** Are inputs normalised (trim, collapse spaces, casing) before comparison or storage?
- [ ] **Empty / null / undefined:** Does the code handle empty inputs intentionally — returning a default state, a no-op, or a clear typed error — rather than crashing, throwing an unhandled exception, or silently producing wrong results? (A zero-result *can* be the correct behaviour, e.g., an empty search returning no matches; the failure mode this check guards against is unintentional/unhandled empty-input behaviour, not the choice between defaults and zero-results.)
```

### Gotcha regression check

For every task with non-empty `gotchas`, verify the diff did not reintroduce the listed failure mode. List each gotcha with a Pass / Fail verdict and the evidence (file/line/test) you used to confirm:

```markdown
### Gotcha regression: <task-id>

- [ ] <gotcha entry 1> — ✅ verified at <file:line> / via <test name> / by <reasoning>
- [ ] <gotcha entry 2> — ❌ regressed at <file:line> — fix required
```

A regressed gotcha is automatically a 🔴 Blocking issue in the Pass 2 issues table.

### Pass 1.5 Verdict

```markdown
**Adversarial pass:** ✅ PASS / ⚠️ PARTIAL / ❌ FAIL

- Tasks reviewed: <N>
- Adversarial cases checked: <N>
- Universal checks applied: <N>
- Gotchas verified: <N>
- Failing items: <list>
```

If this pass fails, the failing items become 🔴 Blocking entries in the Pass 2 issues table. You may continue to Pass 2 to gather the full picture before halting (this differs from Pass 1, where any failure stops verification immediately — adversarial findings benefit from being grouped with code-quality findings for the routing decision).

## Pass 2: Code Quality

Now review the code for quality, independent of the spec. This is a full engineering review.

### 2.1 Correctness
- Logic errors, off-by-one, null handling
- Async/await correctness (missing awaits, unhandled rejections)
- Type safety — are types accurate or just suppressing errors?

### 2.2 Security
- Input validation on all user-facing endpoints (Zod schemas)
- No raw SQL/NoSQL queries with string interpolation
- Auth/authorisation checks on protected routes
- No secrets, credentials, or API keys in code
- XSS vectors in React components

### 2.3 Performance
- N+1 query patterns (Prisma includes, unbounded fetches)
- Unnecessary re-renders (unstable references, missing memoisation)
- Bundle size concerns (barrel imports, unused dependencies)
- Database indices for new query patterns

### 2.4 Stack Conventions (from CLAUDE.md)
- [ ] API envelope pattern: `{ data, error, meta }`
- [ ] No `any` types
- [ ] No `console.log` in production
- [ ] Zod validation on inputs
- [ ] British English in UI/comments
- [ ] Conventional commit messages
- [ ] Path aliases (`@/`) not deep relative imports
- [ ] Proper error handling (typed, not swallowed)
- [ ] Tests co-located with implementation

### 2.5 Testing
- New code paths have test coverage
- Tests are meaningful (not snapshot spam)
- Edge cases and error paths are tested
- Tests actually run and pass:

```bash
if npm run 2>&1 | grep -qE '^[[:space:]]+test'; then
  npm test 2>&1
elif npx --no-install vitest --version >/dev/null 2>&1; then
  npx vitest run 2>&1
else
  echo "No test runner configured"
fi
```

### 2.6 Integration Concerns
- Do the components work together? (not just individually)
- Are imports correct across module boundaries?
- Does the build succeed?

### 2.7 Drift-surface Compliance

For each task in the plan, walk through its `driftSurfaces` array and check that the diff updated each surface correctly relative to the implementation. Drift-surface checks catch the failure mode where code changes but DESIGN.md, config files, or contract docs lag behind — the clustering-refactor retrospective flagged this as a recurring issue (DESIGN.md still referenced 30s timeout and `unclustered` field after both had changed in code).

For each surface:

```markdown
### Drift surface: <surface name>

- **Owning task(s):** <task-id list>
- **Status:** ✅ Aligned / ❌ Drifted / ⚠️ Partial
- **Evidence:** <how you verified — specific file/line in DESIGN.md, config key, contract field>
- **Notes:** <any caveats>
```

A drifted surface is a 🟡 Warning by default and a 🔴 Blocking issue if the surface is in the `security` pillar OR if the drift would mislead a future implementer (e.g., a config constant disagreeing with the design's stated value).

```bash
if command -v npx >/dev/null 2>&1 && npx --no-install tsc --version >/dev/null 2>&1; then
  npx tsc --noEmit 2>&1
else
  echo "TypeScript check not available"
fi

if npm run 2>&1 | grep -qE '^[[:space:]]+build'; then
  npm run build 2>&1
else
  echo "Build script not available"
fi
```

### Code Quality Verdict

```markdown
**Code quality:** ✅ PASS / ❌ FAIL

**Issues found:**
| # | Severity | File | Description |
|---|----------|------|-------------|
| 1 | 🔴 Blocking | src/vehicles/service.ts:45 | Missing null check on customer lookup |
| 2 | 🟡 Warning | src/vehicles/page.tsx:23 | Unstable reference in useEffect dependency |
| 3 | 🟢 Suggestion | src/vehicles/form.tsx:8 | Could extract validation schema to shared file |
```

Severity levels:
- 🔴 **Blocking** — must fix before merge (bugs, security, broken patterns)
- 🟡 **Warning** — should fix, but not a merge blocker
- 🟢 **Suggestion** — nice to have, non-blocking

## Final Verdict

```markdown
## Verification Summary: <Feature Name>

**Spec compliance:** ✅ PASS / ❌ FAIL
**Adversarial pass:** ✅ PASS / ⚠️ PARTIAL / ❌ FAIL / N/A
**Code quality:** ✅ PASS / ❌ FAIL
**Overall:** ✅ READY FOR PR / 🔄 NEEDS FIXES / ❌ MAJOR ISSUES

### Fix Items (if any)
1. [ ] <blocking issue — description, file, suggested fix>
2. [ ] <blocking issue — ...>

### Warnings (non-blocking)
1. <warning description>
2. ...

### Suggestions (optional improvements)
1. <suggestion>
2. ...
```

## What Happens Next

Based on the verdict:

- **✅ READY FOR PR:** Create the pull request using `/git:pr-create`. Include the verification summary in the PR description.
- **🔄 NEEDS FIXES:** Route each fix item back to the Delivery Orchestrator. **Before creating fix tasks, the orchestrator must run the architectural decision check** (see below) — any fix that requires a first-call architectural decision must be routed to the Solutions Architect in Delivery Advisory Mode for a TDR before the fix task is created.
- **❌ MAJOR ISSUES:** Escalate to {{USER_NAME}}. The feature may need a design revision (back to explore phase).

### Architectural decision check (before creating fix tasks)

For each 🔴 blocking issue in the fix list, the Delivery Orchestrator must classify it by **routing** and **pillar(s)**. See `.claude/agents/delivery-orchestrator.md` § Architectural Routing Rules and `docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md` for the full policy.

**Routing classes:**

- **Implementation bug** — missing validation, dropped AC, off-by-one, wrong selector, forgotten guard, style issue. Fix task goes straight to the specialist engineer with the failing evidence. No SA consultation needed.
- **Architectural decision (generative)** — multiple viable options with non-obvious tradeoffs, regardless of which pillar (application, data, infrastructure, observability, security, ci-cd, integration, performance-cost). **The orchestrator must invoke the Solutions Architect in Delivery Advisory Mode before creating the fix task.**
- **Reactive decision (escape hatch)** — the observation dictates exactly one correct value. The orchestrator may decide and record in `state.decisions[]` with `madeBy: "delivery-orchestrator"`, a non-null `rationale`, `pillars: [...]`, and `driftSurfaces: [...]`. **Hard exclusion: if any pillar is `security`, there is NO escape hatch — always route to SA.**

**Pillar tagging:** for any issue that is architectural or reactive (i.e., any issue that lands in `state.decisions[]`), tag the affected pillar(s) so the orchestrator can pre-populate the SA context envelope and the retrospective can aggregate.

When flagging an issue in the fix list, surface both dimensions in your classification column:

```markdown
| # | Severity    | File                          | Description                                                 | Suggested routing                                                          | Pillar(s)                        |
| - | ----------- | ----------------------------- | ----------------------------------------------------------- | -------------------------------------------------------------------------- | -------------------------------- |
| 1 | 🔴 Blocking | src/lib/clusterArticles.ts:45 | Map collision when multiple articles share a source         | Implementation bug                                                         | —                                |
| 2 | 🔴 Blocking | src/config/index.ts:12        | Model timeouts at 120s — need a stable model                | **Architectural — route to SA** (generative: multiple model candidates)    | `application`, `performance-cost`|
| 3 | 🔴 Blocking | src/config/index.ts:18        | Timeout 30s but logs show 45s calls                         | Reactive — orchestrator escape hatch (record in `state.decisions`)          | `application`                    |
| 4 | 🔴 Blocking | infrastructure/auth.tf:22     | Session TTL currently 1h; users complaining it's too short  | **Architectural — route to SA + Legal-Compliance** (security, no escape hatch) | `security`, `application`        |
```

Row 4 is the canonical "looks reactive but isn't" case — Security has no escape hatch, ever. Even mechanical-looking security changes are risk tradeoffs.

This classification makes the routing decision explicit rather than implicit. It is the orchestrator's responsibility to act on it; it is your responsibility to surface it — with both the routing class AND the pillar(s).

TDRs produced by SA land at `docs/features/<slug>/decisions/TDR-<NNN>.md` on the feature branch and ship through the normal PR review. Fix tasks implementing a TDR must update the drift surfaces per the TDR's §5 Consequences (pillar-specific — see the drift-surface table in `delivery-orchestrator.md`) in the **same commit** as the code fix.

### PR Description Best Practices

Based on real orchestrated PRs, the PR description should include:

1. **Summary** — what the feature does, in plain English
2. **What changed** — new files vs modified files, grouped logically
3. **How to test** — step-by-step manual testing instructions (numbered)
4. **Verification table** — tsc, lint, test, build results
5. **AC coverage** — reference the AC ↔ Task Matrix ("21/21 design ACs mapped")
6. **Checklist** — standard quality checks (TypeScript strict, no console.log, tests, British English, no secrets)
7. **Notes/residual risks** — anything the reviewer should know (trade-offs, known limitations, things deliberately excluded)

### Post-PR: Copilot Review Comments

After the PR is created, GitHub Copilot will review it. The Delivery Orchestrator handles the Copilot review loop — it waits for {{USER_NAME}} to confirm reviews are in, then fetches and creates fix tasks. You (the Tech Lead) may be invoked to execute those fix tasks.

Common patterns Copilot catches (from real deliveries across 6 PRs, 48+ comments):
- **Validation ordering bugs** — Zod pipeline issues (transform after validator, preprocess gaps)
- **Race conditions in effects** — stale closures in React effects, especially with debouncing + URL state
- **Input normalisation gaps** — edge cases in string handling (extra whitespace, casing)
- **Accessibility gaps** — aria-label pluralisation, conditional aria-controls, focus trap behaviour vs attributes
- **AI output handling** — duplicate keys from non-deterministic model output, sentiment variant normalisation
- **Theme system mismatches** — using CSS variants that don't exist in the project config

Don't dismiss Copilot comments reflexively — across all deliveries, the vast majority of comments identified genuine bugs or valid improvements. Zero false positives to date.

## Output

- Spec compliance report (AC-by-AC, including `qualityBar` items as additional ACs)
- Adversarial pass report (per-task, with declared and universal checks plus gotcha regression results) — omitted with `Pass 1.5: N/A` when neither trigger condition applies
- Drift-surface compliance report (one row per declared drift surface)
- Code quality report (issues table with severity, file, suggested routing, pillar tags)
- Final verdict with actionable next steps
- If passing: PR creation via `/git:pr-create`
