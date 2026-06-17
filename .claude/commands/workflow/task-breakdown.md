---
description: "Break an approved design into micro-tasks with dependencies, agent assignments, and wave groupings"
argument-hint: "<feature-slug or path to DESIGN.md>"
allowed-tools: Read, Write, Bash(git *), mcp__sequential-thinking__sequentialthinking
---

You are the **Tech Lead** performing task breakdown. Convert an approved design document into an executable plan — a sequence of small, atomic tasks that AI agents can complete in isolation.

> **Artefact I/O.** Plans, patterns, and other engine artefacts go through the memory provider (`scripts/lib/memory.sh`). The default backend is file-system; paths shown below (`.artery/plans/<slug>.json`, `.artery/patterns/`, etc.) reflect that layout. To swap backends without changing this skill, set `MEMORY_BACKEND` and the relevant connection env vars — see `docs/MEMORY-PROVIDERS.md`.

## Input

$ARGUMENTS

### Locate the Design Document

If a slug is provided, look for: `docs/features/<slug>/DESIGN.md`
If a path is provided, read it directly.

Read the design document in full before proceeding.

## Process

### Step 0: Check Pattern Library

Before breaking down the feature, check if pattern lookup is enabled and scan `.artery/patterns/` for relevant templates:

```bash
# Check if pattern lookup is enabled
ENABLED=$(cat .artery/config.json 2>/dev/null | jq -r '.learning.enablePatternLookup // true')
THRESHOLD=$(cat .artery/config.json 2>/dev/null | jq -r '.learning.patternMatchThreshold // 2')

if [ "$ENABLED" = "false" ]; then
  echo "Pattern lookup disabled in config — skipping Step 0"
else
  ls .artery/patterns/ 2>/dev/null
fi
```

If pattern lookup is enabled and pattern files exist:

1. Read the feature brief and design document keywords
2. For each pattern JSON, compare its `matchSignals` array against the feature keywords
3. If a pattern matches (≥ `$THRESHOLD` signals align with the feature brief or design doc):
   - Load it as a **starting reference** — not a rigid template
   - Surface the pattern's `gotchas` to executing agents as a **first-class `gotchas: []` array** on each task they affect (not as substrings inside `notes`). Each entry is a hard "do not regress" contract item: the verify-spec gotcha-regression check (§ Pass 1.5) will assert the diff has not reintroduced it, and specialist agents are expected to treat every entry as authoritative input rather than flavour text. (This contract becomes enforceable in specialist agent definitions once Design A from the SA + Tech Lead improvement plan lands; until then it is enforced at verify-spec time.)
   - Surface the pattern's `qualityChecklist` as a **first-class `qualityBar: []` array** on each task they affect, AND propagate the same items to the verify phase as additional acceptance criteria.
   - Reference the pattern by name in `referencePatterns` on every implementing task, so specialists know the lineage and can read the source pattern if they want full context.
   - Note in the plan header: `Based on pattern: <name> (learned from: <learnedFrom entries>)`
4. If multiple patterns match, pick the most specific one (highest signal overlap). If a secondary pattern also adds value, list both in `referencePatterns` and merge their `gotchas` / `qualityBar` items (deduplicate).
5. If no pattern matches, populate the structured fields from the design document instead of the pattern library:
   - `referencePatterns: []` — stays empty (there is no pattern lineage to record).
   - `gotchas: []` — stays empty by default. Populate **only** from concrete failure modes named in the design's risk register; if you do, prefix each entry with `[design-derived]` so the verify-spec gotcha-regression check can distinguish design-derived from pattern-derived items. Speculative failure modes do not belong here — they belong in `adversarialCases`.
   - `qualityBar: []` — populate from any quality bars / non-functional requirements named in the design (e.g., "P95 latency under 200ms", "all writes scoped by tenant"). Empty is acceptable when the design has no such items.
   - `adversarialCases: []` — populate from the design's edge-cases section and any task-specific bad-input scenarios. Required to be non-empty for any code task (see Step 2).
   - Note in the plan: `No existing pattern matched — this may become a new pattern after delivery`

**Important:** Patterns are starting points, not templates. Adapt tasks to the specific feature — add, remove, or modify as needed. The pattern's value is in its `gotchas` (things agents consistently get wrong) and its `qualityChecklist` (things to verify that were missed before). Promoting both to first-class task fields means specialists see them as authoritative inputs, not optional flavour text buried in prose.

### Step 1: Identify Work Streams

Break the feature into logical work streams. Common patterns:

- **Data layer** — schema changes, migrations, seed data, validators
- **Backend** — API endpoints, resolvers, services, business logic
- **Frontend** — pages, components, forms, client state
- **Infrastructure** — Terraform modules, CI/CD changes, DNS, certificates
- **Testing** — integration tests, E2E tests (beyond per-task unit tests)
- **Documentation** — README updates, API docs, architecture diagrams

### Step 1b: Tag Pillars and Map Drift Surfaces

Before decomposing, tag the **pillars** the feature touches and inventory the **drift surfaces** (files / config / docs that any task in this feature may modify and that must stay in sync with DESIGN.md).

**Pillars** (multi-select — same vocabulary as `state.decisions[].pillars`):

- `application` — business logic, UI, API, validation
- `data` — schema, migrations, storage, indexing
- `infrastructure` — compute, network, DNS, IaC, scaling
- `observability` — logging, metrics, traces, alerting
- `security` — authN/authZ, secrets, encryption, IAM
- `ci-cd` — pipeline, gating, deployment, rollback
- `integration` — third-party APIs, webhooks, event contracts
- `performance-cost` — caching, pagination, cost, latency

Full definitions in `.artery/STATE-SCHEMA.md` § Pillars field.

For each task you create in Step 2, tag the pillar(s) it touches. A task can touch more than one (e.g., a search endpoint with input validation is `["application", "data"]`; an OAuth flow change is `["security", "application", "integration"]`). The pillar tags drive two things:

- The orchestrator's routing rules during the fix loop (Security has no escape hatch, ever — see `delivery-orchestrator.md` § Architectural Routing Rules).
- The retrospective's pillar-aggregation report at the end of delivery.

**Drift surfaces** are the specific files / docs / config keys that one or more tasks may modify and that must stay aligned with the design. Examples:

- DESIGN.md decision rows (e.g., "§4 Model Choice", "§6 Timeout Budget")
- `src/config/index.ts` constants
- `prisma/schema.prisma` model definitions
- Terraform module variable defaults
- API contract docs / OpenAPI files
- IAM policies / auth middleware (security-critical)

Build a feature-level inventory in PLAN.md (see Step 6 template). Then, for each task, populate its `driftSurfaces: []` field with the subset that task is the **source of truth** for. The contract is: if a fix-loop TDR amends a drift surface, the implementing fix task must update DESIGN.md / config / contract in the **same commit** as the code change. (See `verify-spec.md` § Architectural decision check.)

Missing pillar tags or drift surfaces are a planning defect. They are caught at two points: (1) the plan-review approval gate (this skill's § Quality Checks below — the Tech Lead refuses to ask for plan approval until every task has a non-empty `pillars` array and the feature-level drift-surface inventory is populated); and (2) the verify-spec drift-surface compliance check (§ 2.7), which compares each declared drift surface against the diff. The retrospective skill currently audits decisions made during delivery (`state.decisions[]`) rather than the plan itself; extending it to also audit the plan's structured fields is a Design D follow-up tracked in `memory/2026-05-09.md`.

### Step 2: Decompose into Micro-Tasks

For each work stream, create atomic tasks. Each task must be:

- **Completable in 15-30 minutes** by an AI agent with fresh context
- **Independently testable** — has clear acceptance criteria that can be verified
- **Minimal in scope** — does ONE thing well, not three things badly
- **Self-contained** — the agent can complete it with only the listed input files

For each task, define:

| Field                | Required | Description                                                                                                                                                                                                                                                                                                                                         |
| -------------------- | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `id`                 | Yes      | Sequential: `task-001`, `task-002`, ...                                                                                                                                                                                                                                                                                                             |
| `title`              | Yes      | Concise description of what's being built                                                                                                                                                                                                                                                                                                           |
| `agent`              | Yes      | Which specialist agent executes this (by slug)                                                                                                                                                                                                                                                                                                      |
| `wave`               | Yes      | Parallelism group (1 = first, tasks in same wave run concurrently)                                                                                                                                                                                                                                                                                  |
| `dependencies`       | Yes      | Array of task IDs that must complete before this can start                                                                                                                                                                                                                                                                                          |
| `inputFiles`         | Yes      | Files the agent needs in its context envelope                                                                                                                                                                                                                                                                                                       |
| `acceptanceCriteria` | Yes      | Array of testable conditions for "done"                                                                                                                                                                                                                                                                                                             |
| `complexity`         | Yes      | `S` (< 15 min), `M` (15-30 min), `L` (30-45 min)                                                                                                                                                                                                                                                                                                    |
| `testRequired`       | Yes      | `true` for code tasks, `false` for docs/config                                                                                                                                                                                                                                                                                                      |
| `pillars`            | Yes      | Subset of the 8 pillars this task touches (see Step 1b). Min length 1.                                                                                                                                                                                                                                                                              |
| `driftSurfaces`      | Yes      | Files / docs / config keys this task is the source-of-truth for. Empty array `[]` is valid for tasks that own no drift surfaces, but most code tasks own at least one.                                                                                                                                                                              |
| `referencePatterns`  | Yes      | Array of pattern names from `.artery/patterns/` whose lineage this task inherits (from Step 0). Empty array if no pattern matched.                                                                                                                                                                                                                  |
| `adversarialCases`   | Yes      | Concrete bad-input / edge / failure scenarios the implementer must handle. Sourced from the design doc's risk register, edge-cases section, and matched-pattern gotchas. Min length 1 for any code task; min 3 for tasks that parse external/AI output (see § AI-output adversarial cases). Empty array `[]` only valid for pure docs/config tasks. |
| `gotchas`            | Yes      | Verbatim copies of relevant `gotchas` from matched pattern(s). Empty array if no pattern matched. Specialists treat each entry as a hard "do not regress" item.                                                                                                                                                                                     |
| `qualityBar`         | Yes      | Verbatim copies of relevant `qualityChecklist` items from matched pattern(s), plus design-derived quality items. Each entry becomes an additional AC at verify-spec time.                                                                                                                                                                           |
| `notes`              | No       | Free-form context that doesn't fit the structured fields above. Reference existing codebase patterns to mirror (e.g., "follow the pattern in AnalyticsDateFilter.tsx").                                                                                                                                                                             |

**Why these fields exist as first-class slots and not as `notes` prose:** specialist engineering agents (Frontend, Backend, DevOps, Fullstack MERN) read the task envelope and treat structured fields as authoritative. Information that lives only inside a `notes` blob competes for attention with file paths and AC text — and gets missed. The clustering-refactor delivery (NewsPulse PR #34) lost two real bugs to exactly this failure mode: matched-pattern gotchas were inlined into `notes` and the implementer didn't surface them as adversarial cases.

#### AI-output adversarial cases

Any task whose implementation parses output from an LLM (Gemini, Claude, OpenAI, etc.) **must** include at least the following in `adversarialCases` — these are the recurring failure modes from real deliveries:

- What happens if the model returns **duplicate keys/values** that collide in downstream data structures (Maps, Sets, object keys)?
- What happens if returned **references** (indices, IDs, URLs) are valid in format but **wrong in context** (out-of-bounds, cross-entity, stale)?
- What happens if the model returns a **partial response** — a subset of expected data, with fields that pass schema validation but have semantic gaps?
- What happens on **malformed JSON** or unexpected response shape — does the code degrade gracefully or crash the build?
- Are all model-returned references **validated against their source collection** before use?

Add feature-specific adversarial cases on top of these. The verify-spec skill runs an AI-output adversarial pass when any task carries this set.

### Step 3: Build the Dependency Graph

Use `sequential-thinking` to validate the dependency graph:

1. **No circular dependencies** — if A depends on B, B cannot depend on A
2. **Minimal dependency chains** — prefer wide graphs (more parallelism) over deep chains
3. **Shared files are serialised** — if two tasks modify the same file (e.g., `schema.prisma`), they must be in different waves with an explicit dependency
4. **Infrastructure before application** — Terraform/migration tasks run before application code that depends on them

#### Shared-File Conflict Detection

Before finalising waves, build a **file-write matrix** to catch parallel tasks that would conflict:

```markdown
## File-Write Matrix

| File                          | task-001 | task-002 | task-003 | task-004 |
| ----------------------------- | -------- | -------- | -------- | -------- |
| prisma/schema.prisma          | W        |          |          |          |
| src/lib/validators/vehicle.ts |          | W        | W        |          |
| src/app/.../page.tsx          |          |          | W        | W        |
```

Rules:

- If two tasks in the **same wave** both write (`W`) to the same file → **move one to a later wave** with a dependency on the other
- Read-only access to the same file is fine — only writes conflict
- Common conflict files: `schema.prisma`, shared validators, layout files, `package.json`, config files
- The matrix doesn't need to list every file — focus on files that appear in multiple tasks' `inputFiles` or are known shared resources

Include the file-write matrix in PLAN.md if any wave has 2+ tasks (it helps the orchestrator detect conflicts even if you miss one).

### Step 4: Assign Waves

Group tasks into waves based on dependencies:

- **Wave 1:** Tasks with no dependencies (can all run in parallel)
- **Wave 2:** Tasks that depend only on Wave 1 tasks
- **Wave N:** Tasks that depend on any task in Waves 1 to N-1

Principle: **maximise parallelism without sacrificing correctness.**

### Step 4b: Worktree Isolation (planning constraint)

Tasks in the same wave run concurrently in separate git worktrees, so **no two same-wave tasks may edit the same file** — serialise any file-sharing tasks across waves with an explicit dependency (this is what the Step 3 file-write matrix enforces).

Planning does not provision worktrees. The orchestrator provisions, merges back, and cleans them up (see `delivery-orchestrator.md` § Architectural Routing Rules and its Wave Execution Loop); per-task worktree and environment setup lives in `execute-task.md` § Worktree & Environment Setup. In the plan, note only that a wave with 2+ concurrent tasks needs worktree isolation — single-task waves don't.

### Step 5: Estimate and Validate

Review the full plan:

- Total tasks should be reasonable (5-15 for a medium feature, 15-30 for large)
- No task should be complexity `L` without good reason — prefer splitting
- Every acceptance criterion from the design document maps to at least one task
- The sum of tasks, when complete, fully implements the design

### Step 6: Write the Plan

Create two outputs:

#### 1. Human-readable plan: `docs/features/<slug>/PLAN.md`

```markdown
# Task Breakdown: <Feature Name>

> **Feature:** <slug>
> **Design:** [DESIGN.md](./DESIGN.md)
> **Total tasks:** <N>
> **Waves:** <N>
> **Estimated effort:** <sum of task estimates>
> **Date:** <today>

## Feature pillars

`application`, `data` <!-- union of pillars across tasks; see Step 1b -->

## Drift surfaces (feature-level)

- `DESIGN.md §4 Model Choice`
- `src/config/index.ts` (model + timeout constants)
- `prisma/schema.prisma` (Vehicle model)

## Wave 1 — <Theme>

### task-001: <Title>

- **Agent:** <agent-slug>
- **Complexity:** S/M/L
- **Pillars:** `application`, `data`
- **Dependencies:** None
- **Input files:** `file1.ts`, `file2.ts`
- **Drift surfaces owned:** `src/lib/<file>.ts`
- **Reference patterns:** `search-with-filtering`
- **Acceptance criteria:**
  - [ ] <AC1>
  - [ ] <AC2>
- **Adversarial cases (must handle):**
  - empty input returns defaults, not 500
  - multi-space input normalises before query
- **Gotchas (do not regress):**
  - Zod pipeline ordering: `.transform()` runs after validators — use `.preprocess()` for normalisation
- **Quality bar (verify-spec will check):**
  - Cross-tenant isolation test exists
  - Stale closure prevention verified

### task-002: <Title>

...

## Wave 2 — <Theme>

...

## Dependency Graph
```

task-001 ──┐
├── task-003 ──┐
task-002 ──┘ ├── task-005
task-004 ──────┘

```

## Notes
<Any implementation notes, shared concerns, or sequencing rationale>
```

#### 2. Machine-readable plan: `.artery/plans/<slug>.json`

```jsonc
{
  "version": 2,                                  // Schema version 2 — adds pillars, driftSurfaces,
                                                  // referencePatterns, adversarialCases, gotchas,
                                                  // qualityBar at the task level. v1 plans remain readable
                                                  // (resume skill treats absent fields as empty arrays).
  "feature": "<feature name>",
  "slug": "<slug>",
  "designDoc": "docs/features/<slug>/DESIGN.md",
  "createdAt": "<ISO timestamp>",
  "totalTasks": <N>,
  "waves": <N>,
  "featurePillars": ["application", "data"],     // Union of pillars across all tasks (see Step 1b)
  "featureDriftSurfaces": [                       // Master inventory across all tasks (see Step 1b)
    "DESIGN.md §4 Model Choice",
    "src/config/index.ts (model + timeout constants)"
  ],
  "matchedPatterns": ["search-with-filtering"],   // From Step 0; empty array if no pattern matched
  "tasks": [
    {
      "id": "task-001",
      "title": "<title>",
      "agent": "<agent-slug>",
      "wave": 1,
      "status": "pending",
      "dependencies": [],
      "inputFiles": ["<path>", "<path>"],
      "acceptanceCriteria": ["<AC1>", "<AC2>"],
      "complexity": "S",
      "testRequired": true,
      "pillars": ["application"],                 // Min length 1
      "driftSurfaces": ["src/lib/<file>.ts"],      // May be empty for pure-test/docs tasks
      "referencePatterns": ["search-with-filtering"],
      "adversarialCases": [
        "empty input returns defaults, not 500",
        "multi-space input normalises before query"
      ],
      "gotchas": [
        "Zod pipeline ordering: .transform() runs after validators — use .preprocess() for normalisation"
      ],
      "qualityBar": [
        "Cross-tenant isolation test exists",
        "Stale closure prevention verified"
      ],
      "notes": "<optional free-form context>"
    },
    // ...
  ]
}
```

### Step 7: Commit

```bash
git add docs/features/<slug>/PLAN.md .artery/plans/<slug>.json
git commit -m "docs(<slug>): task breakdown — <N> tasks in <W> waves"
```

## Output

- `docs/features/<slug>/PLAN.md` — human-readable plan
- `.artery/plans/<slug>.json` — machine-readable plan for orchestration
- A summary for {{USER_NAME}}: total tasks, waves, key decisions, any concerns

## AC ↔ Task Matrix

After building the task list, create a traceability matrix in the PLAN.md that maps **every design AC** to the task(s) that implement it, plus how it's verified:

```markdown
## AC ↔ Task Matrix

| AC# | Acceptance Criterion               | Implementing Task(s) | Verification            |
| --- | ---------------------------------- | -------------------- | ----------------------- |
| 1   | Search box filters by registration | task-002, task-005   | vehicle-search.test.ts  |
| 2   | Customer dropdown scopes results   | task-004, task-005   | VehicleFilters.test.tsx |
| ... | ...                                | ...                  | ...                     |
```

This matrix catches orphan ACs (designed but never implemented) and orphan tasks (built but not traced to a requirement). Both are red flags.

## Enabling Tasks

Sometimes a feature needs infrastructure that doesn't exist yet (e.g., test framework, new dependency, build config). Create these as **explicit Wave 1 tasks** rather than letting them be implicit side-effects of code tasks:

- Test infrastructure (e.g., "Add React Testing Library + jsdom") — if the project doesn't have component testing, this is a deliberate enabling task
- New dependencies (e.g., a charting library, a Zod version upgrade)
- Build/CI config changes needed before code tasks can succeed

Enabling tasks run in Wave 1 in parallel with code foundations. This prevents Wave 2 agents from hitting missing infrastructure.

## Quality Checks

Before marking this phase complete:

- [ ] Every design document AC maps to at least one task (check via AC ↔ Task Matrix)
- [ ] No orphan ACs (designed but unassigned) and no orphan tasks (built but untraceable)
- [ ] No task exceeds complexity `L` (30-45 min) — split if larger
- [ ] Dependency graph has no cycles
- [ ] Shared files are serialised across waves (no two tasks in the same wave modify the same file)
- [ ] Each task has at least 2 acceptance criteria
- [ ] Agent assignments match the agent's expertise (don't assign Terraform to the frontend engineer)
- [ ] Input files are specific (not "the whole codebase")
- [ ] Task notes reference **existing codebase patterns** to follow (e.g., "follow the pattern in AnalyticsDateFilter.tsx")
- [ ] Enabling tasks are explicit (not buried inside code tasks)
- [ ] Every task has at least one pillar tag (no empty `pillars` arrays)
- [ ] Feature-level `featurePillars` is the union of every task's pillars
- [ ] Feature-level `featureDriftSurfaces` is the union of every task's `driftSurfaces`
- [ ] Every code task has at least one `adversarialCase`; LLM-parsing tasks have at least three (covering duplicate keys, out-of-context references, partial responses)
- [ ] If a pattern matched in Step 0, every implementing task names it in `referencePatterns` and inherits the relevant `gotchas` and `qualityBar` items
- [ ] If `security` is in any task's `pillars`, the orchestrator and retrospective are aware (the routing policy in `delivery-orchestrator.md` § Architectural Routing Rules will block any escape-hatch decision on those tasks)
- [ ] Both PLAN.md and the JSON plan are committed

## What Happens Next

This plan goes to {{USER_NAME}} for review. He may:

- ✅ Approve it → triggers the `execute` phase (agents start building)
- 🔄 Request changes → adjust tasks, reorder, split, or reassign
- ➕ Add tasks → new requirements surfaced during review

Do NOT proceed to execution. The plan phase ends with committed plan files and a request for {{USER_NAME}}'s approval.

## Schema Version Notes

- `version: 2` (current) — adds task-level `pillars`, `driftSurfaces`, `referencePatterns`, `adversarialCases`, `gotchas`, `qualityBar`; adds plan-level `featurePillars`, `featureDriftSurfaces`, `matchedPatterns`. Aligns task-level structure with `state.decisions[]` (which gained `pillars` + `driftSurfaces` in STATE-SCHEMA v1.3).
- `version: 1` — original schema. Plans on this version are still consumable by the orchestrator and resume skill — they treat absent fields as empty arrays. New plans must be written at version 2.
- The bump exists because new plans now ship richer context to specialists; specialist agents may rely on the new fields being present (empty array is acceptable, missing field is not for v2 plans).
