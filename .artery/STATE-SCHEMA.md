# State File Schema

> This file documents the contract for the orchestration state file.
> **Single-feature mode:** `.artery/state.json`
> **Multi-feature mode:** `.artery/state-<slug>.json` (one per active feature)
> State files are **not committed** — they are local ephemeral runtime state.
> Agents read and write state via the `workflow/resume` skill.

## Schema (v1.3)

> **v1.3 (2026-04-24):** Principle-based, pillar-aware architectural routing.
> `decisions[]` entries gain two fields: `pillars: string[]` (mandatory on new entries;
> multi-select from 8 pillars) and `driftSurfaces: string[]` (recommended; retrospective
> flags missing entries). The `class` field is retained but semantically shifts: new
> values are the pillar name (e.g., `infrastructure`) or `"multi"` when the decision
> spans ≥ 2 pillars. Old `class` values (`model-swap`, `timeout`, `schema`, etc.)
> remain valid for historical archived entries and should not be rewritten.
> Non-breaking — old state files parse fine. See
> `docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md`.
>
> **v1.2 (2026-04-24):** Added optional `discoveryBrief` field — a string path pointing to
> the canonical client-intent artefact produced by the Studio Director at Intake Phase 1.
> The Delivery Orchestrator reads this brief first when invoked, and uses it as the
> authoritative reference for client intent throughout delivery. Non-breaking — old state
> files without `discoveryBrief` parse fine (treat absent as `null`).
>
> **v1.1 (2026-04-19):** Added optional `decisions[]` field to record architectural
> decisions made during delivery (see Delivery Advisory Mode in the Solutions Architect
> agent definition). Non-breaking — old state files without `decisions[]` parse fine.
>
> **Agent attribution:** As of the Studio Director / Delivery Orchestrator split
> (2026-04-24), decisions[].madeBy uses `delivery-orchestrator` for the escape-hatch
> path. Older archived state files may use `studio-director` as the madeBy value —
> that remains valid for historical entries and should not be rewritten.


```jsonc
{
  "version": 1,                    // Schema version — bump on breaking changes

  // Feature identity
  "feature": "vehicle-crud",       // Human-readable feature name
  "slug": "vehicle-crud",          // URL/file-safe slug (kebab-case)
  "brief": "Add CRUD operations for vehicles, linked to customers",
  "mode": "studio",                // "studio" | "sprint" — determines phase pipeline

  // Target project (where the code lives — NOT the agents repo)
  "targetProject": "fleet-management",
  "targetProjectPath": "/path/to/projects/fleet-management",
  // Agents repo path — where .artery/config.json lives. Established at init so worktree
  // provisioning, config reads, and cleanup don't rely on $(pwd), which is unreliable
  // across resume / worktree / target-project contexts. Optional (v1.3+) — if absent,
  // the orchestrator falls back to reading config via an explicit <agents-repo-path>
  // placeholder set by operator context.
  "agentsRepoPath": "/Users/you/Documents/Projects/{{STUDIO_NAME}}/{{REPO_HANDLE}}",
  "featureBranch": "feat/vehicle-crud",

  // Discovery Brief path — the canonical client-intent artefact from Intake Phase 1.
  // Set at initialisation if the invocation referenced one, or auto-detected at
  // docs/intake/<slug>/DISCOVERY-BRIEF.md in the target project. Null if the feature
  // was invoked without a Discovery Brief reference (legacy or direct feature work).
  // Optional — absent or null is valid. (v1.2)
  "discoveryBrief": "docs/intake/foodie-social/DISCOVERY-BRIEF.md",

  // Lifecycle
  "phase": "execute",              // Current phase: explore | plan | execute | verify | complete | blocked
  "startedAt": "2026-04-03T10:00:00Z",
  "updatedAt": "2026-04-03T14:30:00Z",

  // Approval gates — tracks {{USER_NAME}}'s approvals at each checkpoint
  "approvals": {
    "design": {                    // After explore phase
      "approved": true,
      "approvedAt": "2026-04-03T11:00:00Z",
      "notes": "Approved with minor changes to the data model"
    },
    "plan": {                      // After plan phase
      "approved": true,
      "approvedAt": "2026-04-03T12:00:00Z",
      "notes": null
    },
    "pr": {                        // After verify phase — final gate
      "approved": false,
      "approvedAt": null,
      "notes": null
    }
  },

  // Plan summary — populated after task-breakdown
  "plan": {
    "totalTasks": 8,
    "waves": 3,
    "currentWave": 2
  },

  // Task list — the execution manifest
  "tasks": [
    {
      "id": "task-001",
      "title": "Prisma schema: Vehicle model + relations",
      "agent": "senior-backend-engineer",   // Which agent executes this
      "wave": 1,                            // Parallelism group
      "status": "complete",                 // pending | running | complete | failed | blocked
      "dependencies": [],                   // IDs of tasks that must complete first
      "inputFiles": [                       // Context envelope — files the agent receives
        "prisma/schema.prisma",
        "docs/features/vehicle-crud/DESIGN.md"
      ],
      "acceptanceCriteria": [               // Testable conditions for "done"
        "Vehicle model with id, make, model, year, vin, customerId fields",
        "Relation to Customer model (many-to-one)",
        "Migration generates without errors"
      ],
      "complexity": "S",                    // S | M | L
      "attempts": 1,                        // How many times this task has been attempted
      "commit": "abc1234",                  // Commit SHA on completion
      "startedAt": "2026-04-03T12:05:00Z",
      "completedAt": "2026-04-03T13:15:00Z",
      "error": null                         // Error message if failed
    },
    // ... more tasks
  ],

  // Review results — populated during verify phase
  "review": {
    "specCompliance": null,         // "pass" | "fail" | null (until verify)
    "codeQuality": null,            // "pass" | "fail" | null
    "issuesFound": [],              // Array of { severity, description, file, line }
    "fixLoopCount": 0,              // How many verify → execute → verify cycles have occurred
    "prNumber": null                // GitHub PR number once created
  },

  // Error log — accumulated errors for debugging
  "errors": [],                     // Array of { timestamp, phase, taskId, message }

  // Architectural decisions made during delivery (v1.1, extended in v1.3)
  // One entry per decision. Recorded by the Delivery Orchestrator whenever a routing
  // rule is triggered (see delivery-orchestrator.md § Architectural Routing Rules).
  // Optional — empty array is valid. Old state files without this field are valid.
  "decisions": [
    {
      "id": "TDR-001",                               // Zero-padded, sequential per feature
      "title": "Gemini model selection for clustering structured output",
      "class": "application",                        // v1.3: primary pillar, or "multi" when >=2 pillars
                                                     // (historical values: model-swap | timeout | schema | algorithm | library | design-edit | other — valid in archived entries, do not rewrite)
      "pillars": ["application"],                    // v1.3 NEW: multi-select enum, mandatory on new entries
                                                     // allowed: application | data | infrastructure | observability | security | ci-cd | integration | performance-cost
      "madeBy": "solutions-architect",               // solutions-architect | delivery-orchestrator (escape hatch only; "studio-director" accepted in archived state files from before the split)
      "madeAt": "2026-04-18T01:30:00Z",              // UTC ISO 8601
      "phase": "verify",                             // Phase when the decision was made
      "fixLoopIteration": 1,                         // 0 if during initial execute; N>=1 during fix loops
      "summary": "Use gemini-2.5-flash (full). Avoid *-lite + thinkingBudget:0 + responseSchema.",
      "artefact": "docs/features/clustering-refactor/decisions/TDR-001.md",
      "rationale": null,                             // Required ONLY when madeBy == delivery-orchestrator (escape hatch justification)
      "driftSurfaces": [                             // v1.3 NEW: recommended, retrospective flags entries missing this
        "src/config/index.ts (model constant)",
        "DESIGN.md §4 Model Choice row",
        "DESIGN.md §6 Timeout Budget row"
      ]
    }
  ]
}
```

## Decisions field — when to record

Entries in `decisions[]` are written by the **Delivery Orchestrator** after a
routing-rule trigger. There are two paths:

1. **Routed to Solutions Architect (default path).** The orchestrator invokes SA in
   Delivery Advisory Mode, receives a Technical Decision Record (TDR) path, then
   appends an entry with `madeBy: "solutions-architect"`. `rationale` is null — the
   TDR itself carries the rationale.
2. **Escape hatch (reactive decisions only, non-Security pillars).** The orchestrator
   makes a call where the data dictates the value and there is no generative choice
   (e.g., raising a 30s timeout to 60s because logs show a 45s call). It appends an
   entry with `madeBy: "delivery-orchestrator"` and **must** include a non-null
   `rationale` explaining why no generative choice existed. SA may review these
   post-hoc. **Security has no escape hatch, ever** — any decision with `"security"`
   in `pillars` must use path 1 (SA, with Legal-Compliance-Advisor in the loop).

## Pillars field (v1.3) — allowed values and semantics

The `pillars` field is a **multi-select** string array. A decision can touch more
than one pillar (e.g., an OAuth change is `["security", "application", "integration"]`).
Minimum length 1; empty arrays are invalid on new entries.

Allowed values:

| Value | Covers |
| --- | --- |
| `application` | Business logic, UI, API surface, domain model behaviour, state, validation |
| `data` | Schema, migrations, storage engine, indexing, retention, query patterns |
| `infrastructure` | Compute, network, DNS, IaC modules, scaling, cost envelope, VPC, regions |
| `observability` | Logging, metrics, traces, alerting, dashboards, SLOs, runbooks |
| `security` | AuthN/AuthZ, secrets, encryption, IAM, TLS, threat model, compliance |
| `ci-cd` | Pipeline stages, gating, deployment strategy, rollback, branch protection |
| `integration` | Third-party APIs, webhooks, event contracts, rate-limit, vendor auth |
| `performance-cost` | Caching, pagination, cost ceilings, throughput targets, latency budgets |

See `delivery-orchestrator.md` § Architectural Routing Rules for the full policy and
`docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md` for the design rationale.

## driftSurfaces field (v1.3) — what to record

Free-form strings naming the specific files, documents, or config surfaces that the
decision affects. Pillar-specific guidance (see Architectural Routing Rules § drift
surfaces for the full table):

- `application` → DESIGN.md decision rows; affected modules; API contracts
- `data` → `schema.prisma`, migration files; DESIGN.md Data Model; seed data
- `infrastructure` → Terraform module paths; IaC variable defaults; cost envelope
- `observability` → Logging config; metric names; alert/dashboard definitions
- `security` → IAM policies; auth middleware; threat model; compliance mapping
- `ci-cd` → Workflow files; branch protection; deploy gates; rollback runbook
- `integration` → Contract docs / OpenAPI; retry policy; vendor config
- `performance-cost` → Cache config; pagination defaults; cost ceilings in DESIGN.md

For SA-routed decisions (path 1), the TDR's §5 Consequences should list the same
surfaces, and the fix-task commit must update them in the same commit as the code
fix. For escape-hatch entries (path 2), `driftSurfaces` is the only record —
retrospectives flag entries without it.

## Retrospective audit rules (v1.3)

The `/workflow:retrospective` skill reads `decisions[]` and flags:

1. **Security escape hatch violation:** any entry with `"security" ∈ pillars` and
   `madeBy == "delivery-orchestrator"` — this is a hard rule breach, Security has
   no escape hatch.
2. **Missing rationale:** any entry with `madeBy == "delivery-orchestrator"` and
   null/empty `rationale`.
3. **Missing pillars:** any entry with an empty or absent `pillars` array
   (historical v1.1/v1.2 entries exempted).
4. **Missing drift surfaces:** any entry with empty `driftSurfaces` — soft flag,
   not a breach but a drift-surface-contract weakness.
5. **Pillar concentration:** aggregate `pillars` across the feature's
   `decisions[]`; flag any pillar with ≥ 2 escape-hatch entries (potential
   under-routing signal — the orchestrator may be treating generative decisions
   as reactive).
6. **Class / pillar mismatch:** new entries with `class` set to a legacy value
   (`model-swap`, `timeout`, etc.) instead of a pillar or `"multi"` — soft flag,
   the value is valid for historical entries but new entries should migrate.

> **Historical note:** Before 2026-04-24, the orchestration role lived inside the
> Studio Director. Archived state files from that era may contain
> `madeBy: "studio-director"` — that is valid for historical entries and should
> not be rewritten. New entries use `delivery-orchestrator`.

## State Transitions

```
[start] → explore → plan → execute → verify → complete
                                  ↑         |
                                  └─────────┘ (fix loop)
```

- `explore → plan`: Requires `approvals.design.approved = true`
- `plan → execute`: Requires `approvals.plan.approved = true`
- `execute → verify`: Requires all tasks `status = "complete"`
- `verify → complete`: Requires `review.specCompliance = "pass"` AND `review.codeQuality = "pass"` AND `approvals.pr.approved = true`
- `verify → execute`: Fix loop — issues found, route fixes back to task agents
- Any phase → `blocked`: Max retries exceeded or unresolvable error — requires human intervention

## Persistence Rules

1. State is written after **every** transition (phase change, task status change, approval)
2. State is **not committed to Git** — `.gitignore` must cover both `.artery/state.json` and `.artery/state-*.json`
3. On workflow completion, state is archived to `.artery/archive/<slug>-<timestamp>.json`
4. The orchestrator reads state on startup via the `resume` skill to continue interrupted workflows

### Multi-Feature State (when `config.stateManagement.multiFeature` is `true`)

Each feature gets its own state file: `.artery/state-<slug>.json`

- Resume requires a slug to identify which feature: `resume <slug>`
- `ls .artery/state-*.json` lists all active workflows
- No two features may use the same project + branch combination
- On completion, the per-slug state file is archived and removed

## Sprint Mode Differences

When `mode = "sprint"`:
- The `explore` phase is skipped entirely
- The `plan` phase produces a lightweight task list (no design doc)
- Only `approvals.pr` is required (design and plan gates are skipped)
- Used for well-understood patterns: bug fixes, small features matching existing code
