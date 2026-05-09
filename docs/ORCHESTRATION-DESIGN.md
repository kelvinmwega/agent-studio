# Orchestration Design: From Agent Library to Autonomous Workflow Engine

> **Status:** ✅ Approved (2026-04-03) — validated via Phase 0 adoption on Fleet Log analytics page  
> **Author:** Kai (AI companion) + {{USER_NAME}}  
> **Date:** 2026-04-03  
> **Approved:** 2026-04-03 by {{USER_NAME}}  
> **Context:** {{STUDIO_NAME}} agents repo currently provides a rich agent library with no workflow orchestration. This document designs the evolution from manual agent selection to an autonomous, quality-gated delivery pipeline — taking the best ideas from GSD-2 and Superpowers while fitting {{STUDIO_NAME}}'s existing team structure.  
> **Validation:** Phase 0 (Adopt & Configure) tested on Fleet Log analytics page — Agent Teams + Superpowers + {{STUDIO_NAME}} agents confirmed working together.
>
> **📜 Post-split note (2026-04-24):** This document describes the pre-split world in which the orchestrator was an *orchestration mode* on the Studio Director agent. As of 2026-04-24, orchestration is owned by the separate `delivery-orchestrator` agent. References to "Studio Director (Orchestration Mode)" in this document should be read as "Delivery Orchestrator". The mechanics (studio/sprint modes, approval gates, state machine, worktrees, fix loop, Delivery Advisory delegation) are unchanged — only the agent housing them has changed. See `docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md` for the split rationale, and `.claude/agents/delivery-orchestrator.md` for the current authoritative definition.

---

## Table of Contents

1. [Problem Statement](#1-problem-statement)
2. [Current State Analysis](#2-current-state-analysis)
3. [Design Principles](#3-design-principles)
4. [Target Architecture](#4-target-architecture)
5. [The Workflow Lifecycle](#5-the-workflow-lifecycle)
6. [State Machine Design](#6-state-machine-design)
7. [Context Isolation Strategy](#7-context-isolation-strategy)
8. [Workflow Skills](#8-workflow-skills)
9. [Parallelism & Dependency Graphs](#9-parallelism--dependency-graphs)
10. [Quality Gates](#10-quality-gates)
11. [Learning & Feedback Loop](#11-learning--feedback-loop)
12. [File & Directory Structure](#12-file--directory-structure)
13. [Integration Points](#13-integration-points)
14. [Migration Path](#14-migration-path)
15. [Risks & Mitigations](#15-risks--mitigations)
16. [Appendix: GSD-2 vs Superpowers Comparison](#appendix-gsd-2-vs-superpowers-comparison)

---

## 1. Problem Statement

{{STUDIO_NAME}} has a capable virtual team: 11 agents spanning studio strategy, architecture, product management, and engineering delivery. Each agent has deep role-specific knowledge, tools, and communication style. The team proved itself on Fleet Log — shipping infrastructure, CRUD features, and CI/CD from design to production.

**The bottleneck is orchestration.** Today, {{USER_NAME}} is the orchestrator:

- He selects which agent to invoke for each task
- He sequences work manually (Architect → Tech Lead → Frontend → DevOps)
- He transfers context between agent sessions by copy-pasting or referencing files
- He tracks progress in his head or in memory files
- He decides when work is "done enough" to merge

This works for one project at a time. It doesn't scale to:

- Running multiple features in parallel
- Maintaining quality consistency across all deliveries
- Reducing {{USER_NAME}}'s cognitive overhead on routine orchestration decisions
- Operating autonomously on well-defined work while {{USER_NAME}} focuses on strategy

**Goal:** Transform the agent library into a workflow engine where {{USER_NAME}} provides a brief and the system delivers a reviewed, tested, merge-ready PR — with {{USER_NAME}} approving at key decision points, not micromanaging every step.

---

## 2. Current State Analysis

### What exists (strengths to preserve)

| Asset | Value |
|-------|-------|
| **11 role-specific agents** | Deep personas with genuine expertise boundaries — not generic "do everything" agents |
| **CLAUDE.md constitution** | Shared conventions (TypeScript, commits, API envelope, British English) enforced across all agents |
| **8 workflow skills** (commands/prompts) | PR creation, code review, story writing, ADR, tech debt, API design, test plan, commit messages |
| **6 coding rules** | Auto-loaded per file type (TypeScript, Next.js, NestJS, Terraform, testing, git) |
| **7 lifecycle hooks** | Format-on-save, type-check, guard sensitive files, test-on-change, audit logging, etc. |
| **Dual-platform support** | Full agent coverage in Claude Code (`.claude/agents/`), which VS Code Copilot also picks up directly |
| **Canonical stack** | Well-defined technology choices with documented deviation rules |

### What's missing (gaps to fill)

| Gap | Impact |
|-----|--------|
| **No orchestrator** | {{USER_NAME}} manually sequences all work |
| **No state tracking** | No persistent record of where a feature is in the pipeline |
| **No context isolation** | Agents inherit whatever's in the current session — context degrades over long sessions |
| **No dependency awareness** | No understanding of which tasks can run in parallel vs. which must wait |
| **No mandatory quality gates** | Code review and testing are available but not enforced in the workflow |
| **No verification loop** | No systematic check that output matches the original spec |
| **No learning mechanism** | Agents don't improve their patterns based on past outcomes |
| **No design brainstorming phase** | Requirements go straight to implementation without structured exploration |

---

## 3. Design Principles

These principles guide every decision in this document. When in doubt, refer back here.

### 3.1 — {{USER_NAME}} is the CEO, not the foreman

The orchestrator handles routing, sequencing, and state. {{USER_NAME}} approves designs, reviews final output, and makes strategic calls. He should never need to tell the system "now run the frontend agent."

### 3.2 — Fresh context is non-negotiable

Every task gets a clean agent session with only the context it needs. This is the single biggest lesson from both GSD-2 and Superpowers. Long-running sessions accumulate noise that degrades output quality. Each agent invocation should receive:

- The task description and acceptance criteria
- Relevant source files (not the entire codebase)
- The project constitution (CLAUDE.md / rules)
- Nothing else

### 3.3 — The team structure is the architecture

Don't flatten agents into generic "executor" roles. The Studio Director, Solutions Architect, Tech Lead, and engineers each have genuine expertise boundaries. The orchestrator routes work to the right specialist — it doesn't try to be one.

### 3.4 — Enforce quality through structure, not willpower

Quality gates (design review, task breakdown validation, TDD, code review, spec verification) should be **mandatory steps in the pipeline**, not optional suggestions. An agent can't skip testing because it "seems simple." The workflow makes the right thing the default thing.

### 3.5 — Parallelism where safe, serialisation where necessary

Independent tasks (frontend + backend after a shared API contract is agreed) should run concurrently. Dependent tasks (deploy after build) must wait. The orchestrator manages this automatically based on the dependency graph.

### 3.6 — Files are the source of truth

All state lives on disk in the repo — not in session memory, not in a database, not in {{USER_NAME}}'s head. This means any agent (or {{USER_NAME}}) can inspect progress at any time, and the system can recover from interrupted sessions.

### 3.7 — Incremental adoption

The system must work if you use 10% of it. Phase 1 should be useful on day one — not require the entire pipeline to be built before it delivers value. Each phase adds capability without breaking what came before.

---

## 4. Target Architecture

### High-Level Flow

```mermaid
flowchart TD
    subgraph Input
        A[Feature Brief] -->|natural language or spec file| B[Studio Director / Orchestrator]
    end

    subgraph Explore ["Phase 1: Explore"]
        B --> C[Socratic Brainstorming]
        C --> D[Design Document]
        D --> E{{{USER_NAME}} Approves?}
        E -->|No| C
        E -->|Yes| F
    end

    subgraph Plan ["Phase 2: Plan"]
        F[Task Breakdown] --> G[Dependency Graph]
        G --> H[Micro-Tasks with ACs]
        H --> I{{{USER_NAME}} Approves?}
        I -->|No| F
        I -->|Yes| J
    end

    subgraph Execute ["Phase 3: Execute"]
        J[Orchestrator] --> K[Wave 1: Independent Tasks]
        K --> L[Wave 2: Dependent Tasks]
        L --> M[Wave N...]
    end

    subgraph Verify ["Phase 4: Verify"]
        M --> N[Spec Verification]
        N --> O[Integration Test]
        O --> P[Code Review]
        P --> Q{All Gates Pass?}
        Q -->|No| R[Fix Loop]
        R --> N
        Q -->|Yes| S[PR Ready for {{USER_NAME}}]
    end
```

### Agent Routing Map

The orchestrator doesn't do the work — it routes work to the right agent at each phase:

| Phase | Primary Agent | Supporting Agents | Output |
|-------|--------------|-------------------|--------|
| **Explore** | Solutions Architect | Studio Director (strategic fit), Product Manager (user stories) | Design document + user stories |
| **Plan** | Tech Lead | Product Manager (acceptance criteria) | Task breakdown with dependency graph |
| **Execute** | Per-task specialist | — | Code changes on feature branch |
| **Verify** | Tech Lead | Original task agent (fix loop) | Review report + spec compliance |

### The Orchestrator Role

The orchestrator is **not a new agent**. It's a **workflow mode for the Studio Director** — the agent who already owns project intake and strategic routing. When the Studio Director receives a feature brief, it enters orchestration mode:

1. Determines which phase the work is in (or starts from Explore)
2. Reads the state file (`.artery/state.json`)
3. Invokes the right agent for the current phase
4. Captures output and updates state
5. Checks quality gates before advancing to the next phase
6. Requests {{USER_NAME}}'s approval at designated checkpoints

This keeps the agent count at 11 and avoids a "god orchestrator" that tries to understand everything. The Studio Director delegates — which is exactly what a studio director does.

---

## 5. The Workflow Lifecycle

### Phase 1: Explore (Discuss & Design)

**Inspired by:** GSD's Discuss phase + Superpowers' Socratic Brainstorming

**What happens:**

1. The Studio Director receives a feature brief (natural language description, a spec file, or a GitHub issue)
2. It evaluates strategic fit (should we build this? does it align with {{STUDIO_NAME}}'s goals?)
3. It hands off to the Solutions Architect for technical exploration
4. The Solutions Architect runs a **Socratic dialogue** — asking clarifying questions about:
   - User personas and use cases
   - Edge cases and error states
   - Performance and scale requirements
   - Compliance implications
   - Integration points with existing systems
5. The Solutions Architect produces a **Design Document** using the existing Solution Design Output Format (already defined in the agent's prompt)
6. The Product Manager contributes **user stories with acceptance criteria**
7. The combined output is committed as `docs/features/<feature-slug>/DESIGN.md`

**Quality gate:** {{USER_NAME}} reviews and approves the design. He can request changes, and the loop repeats.

**Why this matters:** Today, the team jumps straight to implementation. This phase catches misunderstandings, scope creep, and architectural dead ends before any code is written. The Socratic approach surfaces assumptions that would otherwise become bugs.

### Phase 2: Plan (Task Breakdown)

**Inspired by:** GSD's Plan phase + Superpowers' Micro-Task Planning

**What happens:**

1. The Tech Lead receives the approved Design Document
2. It breaks the design into **micro-tasks** — small, atomic units of work (target: 15-30 minutes each for an AI agent)
3. Each task specifies:
   - **Agent assignment** (which specialist runs this)
   - **Input files** (what context the agent needs)
   - **Acceptance criteria** (testable conditions for "done")
   - **Dependencies** (which tasks must complete first)
   - **Estimated complexity** (S/M/L)
   - **Branch strategy** (feature branch name, whether to use git worktree)
4. Tasks are organised into **waves** — groups of tasks that can run in parallel
5. The full plan is committed as `docs/features/<feature-slug>/PLAN.md` and the machine-readable version as `.artery/plans/<feature-slug>.json`

**Quality gate:** {{USER_NAME}} reviews the task breakdown. This is the last human checkpoint before autonomous execution begins.

**Why this matters:** Poorly broken-down tasks are the #1 cause of AI agent failure. A task that's too large loses context; a task that's too vague produces the wrong output. The Tech Lead's planning expertise (already defined in the agent prompt) makes this structured rather than ad-hoc.

### Phase 3: Execute (Build)

**Inspired by:** GSD's wave-based execution + Superpowers' subagent-driven development

**What happens:**

1. The orchestrator reads the plan and identifies Wave 1 (tasks with no dependencies)
2. For each task in the wave, it spawns a **fresh agent session** with:
   - The task description and acceptance criteria
   - Only the files listed in the task's `input_files`
   - The relevant coding rules (auto-loaded by Claude Code based on file type)
   - The project constitution (CLAUDE.md)
3. Each agent works on a **feature branch** (or git worktree for parallel work)
4. Each completed task produces an **atomic git commit** with a conventional commit message
5. When Wave 1 completes, the orchestrator runs Wave 2, and so on
6. If a task fails (tests don't pass, type errors, acceptance criteria not met), the orchestrator **retries once** with error context, then flags for human review

**TDD enforcement (from Superpowers):**

For code tasks (not docs, not infra), the execution skill enforces:

1. **RED:** Write failing tests that match the acceptance criteria
2. **GREEN:** Write minimal code to make the tests pass
3. **REFACTOR:** Clean up without changing behaviour

This is enforced by the workflow skill, not by hoping the agent remembers. The skill checks that test files exist before accepting the task as complete.

**Why this matters:** Parallel execution is the speed multiplier. Fresh context per task is the quality multiplier. TDD enforcement catches regressions at the source instead of during review.

### Phase 4: Verify (Review & Validate)

**Inspired by:** GSD's Verify phase + Superpowers' systematic code review

**What happens:**

1. All tasks are complete and committed to the feature branch
2. The Tech Lead runs a **two-pass review**:
   - **Pass 1 — Spec compliance:** Does the implementation match the Design Document and acceptance criteria? Are all user stories satisfied?
   - **Pass 2 — Code quality:** Are patterns consistent with the codebase? Are there security issues? Is error handling comprehensive? Does it follow the API envelope pattern?
3. If issues are found, the orchestrator routes fixes back to the original task agent (with fresh context + the review comments)
4. Once review passes, the Tech Lead runs a **spec verification** — a structured checklist of every acceptance criterion marked pass/fail
5. The orchestrator creates a **Pull Request** using the existing `/project:git:pr-create` skill
6. The PR description includes: design doc link, task breakdown summary, spec verification results, and review notes

**Quality gate:** {{USER_NAME}} reviews the PR. GitHub Copilot is also configured as a reviewer (existing setup). This is the final human checkpoint.

**Why this matters:** The verify phase catches integration issues that per-task testing misses. The two-pass review mirrors how experienced engineers actually review code — first checking intent, then checking implementation.

---

## 6. State Machine Design

### State File: `.artery/state-<slug>.json`

> **Multi-feature mode (default):** Each feature gets its own state file: `.artery/state-<slug>.json`. The `resume` skill accepts a slug to select which feature to resume; if only one is active, it auto-selects.
> **Legacy single-feature mode:** Uses `.artery/state.json` when `config.stateManagement.multiFeature` is `false`.

```jsonc
{
  "version": 1,
  "feature": "vehicle-crud",
  "slug": "vehicle-crud",
  "brief": "Add CRUD operations for vehicles, linked to customers",
  "phase": "execute",           // explore | plan | execute | verify | complete | blocked
  "startedAt": "2026-04-03T10:00:00Z",
  "updatedAt": "2026-04-03T14:30:00Z",
  "approvals": {
    "design": {
      "approved": true,
      "approvedAt": "2026-04-03T11:00:00Z",
      "notes": "Approved with minor changes to the data model"
    },
    "plan": {
      "approved": true,
      "approvedAt": "2026-04-03T12:00:00Z"
    },
    "pr": {
      "approved": false
    }
  },
  "plan": {
    "totalTasks": 8,
    "waves": 3,
    "currentWave": 2
  },
  "tasks": [
    {
      "id": "task-001",
      "title": "Prisma schema: Vehicle model + relations",
      "agent": "senior-backend-engineer",
      "wave": 1,
      "status": "complete",      // pending | running | complete | failed | blocked
      "dependencies": [],
      "attempts": 1,
      "commit": "abc1234",
      "completedAt": "2026-04-03T13:15:00Z"
    },
    {
      "id": "task-002",
      "title": "Vehicle list page with server actions",
      "agent": "senior-frontend-engineer",
      "wave": 2,
      "status": "running",
      "dependencies": ["task-001"],
      "attempts": 1,
      "startedAt": "2026-04-03T13:20:00Z"
    }
    // ...
  ],
  "review": {
    "specCompliance": null,     // null until verify phase
    "codeQuality": null,
    "prNumber": null
  },
  "errors": []                  // accumulated errors for debugging
}
```

### State Transitions

```mermaid
stateDiagram-v2
    [*] --> explore: Feature brief received
    explore --> plan: Design approved
    explore --> explore: Design rejected (revise)
    plan --> execute: Plan approved
    plan --> plan: Plan rejected (revise)
    execute --> verify: All tasks complete
    execute --> execute: Task failed (retry)
    execute --> blocked: Max retries exceeded
    verify --> execute: Fix loop (issues found)
    verify --> complete: All gates pass + PR approved
    blocked --> execute: Human unblocks
    complete --> [*]
```

### Persistence Rules

- State is written to `.artery/state.json` after every transition
- State is **not committed to Git** — it is local ephemeral runtime state
- The orchestrator reads state on startup to resume interrupted workflows on the same working copy
- On completion, old state files are archived to `.artery/archive/` or removed as part of cleanup

---

## 7. Context Isolation Strategy

### The Problem

Long-running AI sessions accumulate context that degrades output quality. By task #5, the agent is carrying context from tasks #1-4 that may actively confuse it.

### The Solution: Context Envelopes

Each agent invocation receives a **context envelope** — a minimal, curated package of exactly what it needs:

```
┌─────────────────────────────────────────┐
│             Context Envelope             │
├─────────────────────────────────────────┤
│ 1. Task description + acceptance criteria│
│ 2. Relevant source files (listed in task)│
│ 3. CLAUDE.md (project constitution)      │
│ 4. Applicable rules (auto-loaded)        │
│ 5. Design document (read-only reference) │
│ 6. Previous task output (if dependency)  │
│                                          │
│ ❌ NOT included:                         │
│   - Other tasks' context                 │
│   - Chat history from other phases       │
│   - Unrelated source files               │
│   - State management internals           │
└─────────────────────────────────────────┘
```

### Implementation

**For Claude Code:** Use the `--agent` flag with `--print` mode or programmatic invocation. Each task spawns a fresh `claude` process with targeted file references.

**For OpenClaw:** Use `sessions_spawn` with `mode: "run"` (one-shot, isolated). The task prompt includes only the context envelope contents.

**For manual use:** The existing workflow still works — {{USER_NAME}} can invoke any agent directly in Claude Code. The orchestrator is additive, not replacing.

### Git Worktrees for Parallel Isolation

When multiple tasks run in parallel (Wave execution), each task operates in a **git worktree** to avoid file conflicts:

```bash
# Orchestrator creates worktrees for Wave 2 tasks
git worktree add .artery/worktrees/task-002 feature/vehicle-crud
git worktree add .artery/worktrees/task-003 feature/vehicle-crud

# Each agent works in its own worktree
# On completion, orchestrator merges worktree commits back to the feature branch
# Then removes the worktree
git worktree remove .artery/worktrees/task-002
```

This prevents the "two agents editing the same file" problem without requiring complex merge resolution.

---

## 8. Workflow Skills

Workflow skills are the glue between phases. They're reusable markdown instructions that agents follow — enforcing process without hard-coding it into agent prompts.

### New Skills to Create

These complement the existing 8 skills (PR create, code review, story, ADR, tech debt, API design, test plan, commit):

| Skill | File | Purpose | Used By |
|-------|------|---------|---------|
| **Explore** | `.claude/commands/workflow/explore.md` | Socratic brainstorming protocol — structured questions, design document output format | Solutions Architect |
| **Task Breakdown** | `.claude/commands/workflow/task-breakdown.md` | Convert design doc into micro-tasks with dependencies, agents, ACs | Tech Lead |
| **Execute Task** | `.claude/commands/workflow/execute-task.md` | Single task execution protocol — read envelope, implement, test, commit | All engineers |
| **TDD Cycle** | `.claude/commands/workflow/tdd.md` | RED-GREEN-REFACTOR enforcement — check tests exist before marking complete | All engineers |
| **Verify Spec** | `.claude/commands/workflow/verify-spec.md` | Acceptance criteria checklist — walk through each AC and mark pass/fail | Tech Lead |
| **Review Code** | *(extends existing)* `.claude/commands/review/code-review.md` | Add spec compliance pass + structured output format | Tech Lead |
| **Resume** | `.claude/commands/workflow/resume.md` | Read state file, determine next action, continue workflow | Orchestrator |

### Skill Format

Each skill follows the same pattern:

```markdown
# Skill: [Name]

## Trigger
[When this skill activates — manual invocation or orchestrator routing]

## Inputs
[What context the agent needs — files, state, previous outputs]

## Process
[Step-by-step instructions the agent follows]

## Output
[Expected deliverable — file, commit, state update]

## Quality Checks
[Conditions that must be true before the skill is considered complete]
```

### Interaction with Existing Skills

The new workflow skills **compose with** existing skills, not replace them:

- `workflow/execute-task` calls `git/commit` when the task is done
- `workflow/verify-spec` calls `review/code-review` as part of verification
- `workflow/explore` calls `planning/story` to produce user stories
- `workflow/task-breakdown` calls `planning/api-design` when the feature involves new APIs

---

## 9. Parallelism & Dependency Graphs

### Wave-Based Execution

Tasks are grouped into waves based on their dependency graph. Tasks within a wave have no dependencies on each other and can run concurrently.

```mermaid
gantt
    title Example: Vehicle CRUD Feature
    dateFormat HH:mm
    axisFormat %H:%M

    section Wave 1 (no deps)
    Prisma schema + migration       :task1, 00:00, 20min
    Zod validators                  :task2, 00:00, 15min

    section Wave 2 (depends on Wave 1)
    Vehicle list page               :task3, after task1, 25min
    Create vehicle form             :task4, after task1, 25min
    Vehicle detail page             :task5, after task1, 20min

    section Wave 3 (depends on Wave 2)
    Edit vehicle form               :task6, after task3, 20min
    Delete vehicle action           :task7, after task3, 15min

    section Wave 4 (depends on all)
    Integration test suite          :task8, after task6, 30min
```

### Dependency Rules

1. **Data layer before UI** — schema, migrations, and validators must complete before pages that use them
2. **Shared components before pages** — reusable form components before the pages that consume them
3. **Infrastructure before deployment** — Terraform changes before deploy scripts
4. **Tests alongside implementation** — when TDD is enforced, the test file is part of the same task (not a separate task)

### Concurrency Limits

- **Default:** 2 parallel agents (matches typical Claude Code concurrency)
- **Configurable:** Up to 4 for large features on capable hardware
- **Serial fallback:** If worktrees aren't available, tasks within a wave run sequentially
- Set via `.artery/config.json`:

```jsonc
{
  "maxParallelTasks": 2,
  "useWorktrees": true,
  "retryLimit": 1,
  "approvalMode": "checkpoint"  // "checkpoint" = approve at phase boundaries | "autonomous" = only approve PR
}
```

---

## 10. Quality Gates

Quality gates are **mandatory checkpoints** that must pass before the workflow advances. They cannot be skipped.

### Gate Definitions

| Gate | Phase Transition | What's Checked | Who Checks | Fail Action |
|------|-----------------|----------------|------------|-------------|
| **Design Approval** | Explore → Plan | Design doc complete, strategic fit confirmed, user stories have ACs | {{USER_NAME}} (human) | Loop back to Explore |
| **Plan Approval** | Plan → Execute | Tasks are atomic, dependencies make sense, no unbounded tasks, ACs are testable | {{USER_NAME}} (human) | Loop back to Plan |
| **Task Completion** | Per task | Tests pass, type-check clean, acceptance criteria met, conventional commit | Automated | Retry once, then flag |
| **TDD Compliance** | Per code task | Test file exists, tests ran, coverage didn't decrease | Automated (skill) | Block until tests added |
| **Spec Verification** | Execute → Verify | Every acceptance criterion from the design doc checked pass/fail | Tech Lead (agent) | Route fixes to original agent |
| **Code Review** | Execute → Verify | Two-pass review (spec + quality), no security issues, patterns consistent | Tech Lead (agent) | Route fixes to original agent |
| **PR Approval** | Verify → Complete | PR reviewed by {{USER_NAME}} + Copilot, CI passes | {{USER_NAME}} (human) + CI | Revise per feedback |

### Approval Modes

Two modes to suit different situations:

- **Checkpoint mode** (default): {{USER_NAME}} approves at design, plan, and PR stages. Best for new feature work where design decisions matter.
- **Autonomous mode**: {{USER_NAME}} only approves the final PR. Best for well-understood tasks (bug fixes, tech debt, repetitive patterns) where the system has enough context to make good decisions independently.

Set per feature in `.artery/state.json` or globally in `.artery/config.json`.

---

## 11. Learning & Feedback Loop

> **Status:** ✅ Implemented (Phase D, 2026-04-11)

### The Problem

Every feature delivery generates lessons — which prompts worked well, which task breakdowns were too large, which patterns the agents struggled with. Before Phase D, these lessons lived in Kai's memory files, ORCHESTRATION-DESIGN.md Appendix B, or {{USER_NAME}}'s head — none of which agents could read before starting work.

The first 4 orchestrated deliveries (vehicle-search, service-search, customer-search, job-cards) generated concrete, recurring bugs that Copilot caught every time: Zod pipeline ordering, stale closures in debounce effects, multi-tenant write scoping, JSON.parse safety in transforms. Each delivery started from zero knowledge of past deliveries.

### Three Outputs Per Delivery

After each completed feature (phase transition to `complete`), the Studio Director delegates a retrospective to the Tech Lead via `/workflow:retrospective`. This produces up to three outputs:

#### 1. Retrospective (always)

Stored in `.artery/retrospectives/<slug>.md`. A structured post-mortem containing:

- **Metrics:** duration, task count, waves, fix loops, Copilot comments, tests added, lines changed
- **What worked:** concrete, reusable observations (not vague praise)
- **What broke:** each issue with root cause analysis (where, what happened, why, how resolved)
- **Copilot review findings:** categorised table (validation, security, race-condition, data-handling, performance, style) with genuine bug / valid improvement / false positive ratings
- **Pattern analysis:** does this feature match or extend an existing pattern?
- **Recommendations count:** pointer to the recommendations file

#### 2. Pattern Template (when applicable)

Stored in `.artery/patterns/<name>.json`. Created when 2+ deliveries of the same type establish a stable pattern. Updated when new deliveries add gotchas.

Pattern schema is documented in `.artery/PATTERN-SCHEMA.md`. Key fields:

- `matchSignals` — keywords for automated matching during task breakdown
- `typicalTasks` — canonical task breakdown with agent assignments and notes
- `gotchas` — real bugs from past deliveries (surfaced to executing agents via task notes)
- `qualityChecklist` — additional ACs derived from real review findings
- `learnedFrom` — provenance: which features contributed to this pattern

Example: the `search-with-filtering` pattern was extracted after vehicle-search (PR #17), service-search (PR #18), and customer-search (PR #19) all hit the same three bugs.

#### 3. Recommendations (when applicable)

Stored in `.artery/recommendations/<slug>.md`. Specific, actionable changes to agent prompts, workflow skills, or config — each with:

- **Target file** and section
- **Exact text** to add or modify
- **Rationale** (why this change prevents the issue)
- **Source** (which feature and which Copilot comment/retry/fix loop)

{{USER_NAME}} reviews recommendations and marks each: ✅ Apply / ❌ Decline / 🔄 Defer. This keeps the human in the loop on prompt evolution without making him the bottleneck on every delivery.

### How Patterns Are Consumed

The learning loop integrates at two points in the pipeline:

#### During Planning (task-breakdown Step 0)

Before breaking down a feature, the Tech Lead scans `.artery/patterns/` for matching templates:

1. Compare each pattern's `matchSignals` against feature brief + design doc keywords
2. If a match is found (≥ `config.learning.patternMatchThreshold` signals), load as a starting reference
3. Include the pattern's `gotchas` in relevant task `notes` fields
4. Include the pattern's `qualityChecklist` as additional acceptance criteria
5. Note in the plan: "Based on pattern: `<name>` (learned from: `<learnedFrom>`)"

This means the third search feature is faster and higher quality than the first, because the agents know the traps.

#### During Execution (execute-task context envelope)

Task notes may contain pattern-sourced warnings (e.g., "⚠️ Pattern gotcha: Zod pipeline ordering — transforms MUST run after all validators"). Executing agents are instructed to read and internalise these before coding.

### Pattern Template Example

```jsonc
// .artery/patterns/search-with-filtering.json
{
  "name": "search-with-filtering",
  "version": 1,
  "description": "Search + filter UI for a Prisma model — URL state, debounced input, server-side filtering",
  "matchSignals": ["search", "filter", "query", "URL params", "debounce"],
  "typicalTasks": [
    {
      "title": "Prisma query builder helper",
      "agent": "senior-backend-engineer",
      "complexity": "M",
      "notes": "Extract into src/lib/ for testability. Use safeParse on URL params."
    },
    {
      "title": "Zod validation schema for search/filter params",
      "agent": "senior-backend-engineer",
      "complexity": "S",
      "notes": "⚠️ Zod pipeline ordering — transforms MUST run after all validators."
    }
  ],
  "typicalWaves": 3,
  "gotchas": [
    "Zod pipeline ordering: transforms run after validators — .transform() after .cuid() will fail on empty strings",
    "Debounce + URL state: use ref for latest values to prevent stale closure firing",
    "Whitespace normalisation: multi-space input won't match single-space DB records",
    "Cross-tenant: always include workshopId/tenantId in WHERE clauses, even after existence check"
  ],
  "qualityChecklist": [
    "Cross-tenant isolation test exists",
    "Stale closure prevention verified",
    "Input normalisation handles whitespace and casing edge cases"
  ],
  "learnedFrom": [
    { "feature": "vehicle-search", "project": "fleet-management", "pr": 17, "date": "2026-04-09" },
    { "feature": "service-search", "project": "fleet-management", "pr": 18, "date": "2026-04-10" }
  ],
  "createdAt": "2026-04-11",
  "updatedAt": "2026-04-11"
}
```

### Cross-Project Learning

Patterns live in the agents repo ({{REPO_HANDLE}}), not in any target project. This means:

- **Patterns travel with the team.** New projects benefit from day one.
- **Patterns are studio IP.** The accumulated knowledge of every delivery is stored and versioned.
- **Different projects extend the same patterns.** A new gotcha discovered on F1 Companion updates the same pattern file.

### Configuration

The learning loop is controlled via `.artery/config.json` → `learning`:

```jsonc
{
  "learning": {
    "enableRetrospective": true,     // Run /workflow:retrospective after each delivery
    "enablePatternLookup": true,     // Check patterns before task breakdown
    "patternMatchThreshold": 2,      // Minimum matchSignals to consider a pattern
    "patternCreationThreshold": 2    // Minimum deliveries before extracting a pattern
  }
}
```

### Cost Analysis

The retrospective adds one Tech Lead agent invocation per completed feature. Estimated token cost is minimal relative to the feature itself (which may involve 10-20+ agent calls). The ROI is in avoided rework — each prevented Copilot catch is a fix loop that didn't happen.

---

## 12. File & Directory Structure

```
{{REPO_HANDLE}}/
├── .artery/                              # Orchestration runtime (gitignored selectively)
│   ├── config.json                       # Global orchestration settings
│   ├── STATE-SCHEMA.md                   # State file format documentation
│   ├── PATTERN-SCHEMA.md                 # Pattern template format documentation
│   ├── state-<slug>.json                 # Per-feature workflow state (gitignored, ephemeral)
│   ├── plans/                            # Machine-readable task plans
│   │   └── <feature-slug>.json
│   ├── patterns/                         # Learned patterns from past deliveries (studio IP)
│   │   ├── prisma-crud.json
│   │   ├── search-with-filtering.json
│   │   └── status-state-machine.json
│   ├── retrospectives/                   # Post-delivery retrospective logs
│   │   └── <feature-slug>.md
│   ├── recommendations/                  # Actionable skill/agent change proposals
│   │   └── <feature-slug>.md
│   ├── worktrees/                        # Git worktrees for parallel execution (gitignored)
│   └── archive/                          # Completed state files
├── .claude/
│   ├── agents/                           # Agent personas (existing — unchanged)
│   │   ├── studio-director.md            # + orchestration mode additions
│   │   ├── solutions-architect.md
│   │   ├── tech-lead.md
│   │   └── ...
│   ├── commands/
│   │   ├── git/                          # Existing skills
│   │   ├── planning/                     # Existing skills
│   │   ├── review/                       # Existing skills (extended)
│   │   └── workflow/                     # Orchestration workflow skills
│   │       ├── explore.md
│   │       ├── task-breakdown.md
│   │       ├── execute-task.md
│   │       ├── tdd.md
│   │       ├── verify-spec.md
│   │       ├── resume.md
│   │       └── retrospective.md          # Phase D — post-delivery learning loop
│   ├── hooks/                            # Existing hooks (unchanged)
│   └── rules/                            # Existing rules (unchanged)
├── .github/
│   ├── prompts/                          # Copilot prompts (mirrors of Claude commands)
│   └── copilot-instructions.md           # Shared baseline for Copilot interactions
├── docs/
│   ├── ORCHESTRATION-DESIGN.md           # This document
│   └── features/                         # Feature design docs (created per feature)
│       └── <feature-slug>/
│           ├── DESIGN.md
│           └── PLAN.md
├── CLAUDE.md                             # Existing constitution (add orchestration section)
└── README.md                             # Update with orchestration docs
```

### What's gitignored

```gitignore
# .artery runtime
.artery/worktrees/
.artery/state.json          # Local runtime state (not committed — ephemeral per working copy)

# Keep these tracked
# .artery/config.json          — shared settings
# .artery/STATE-SCHEMA.md      — state file format docs
# .artery/PATTERN-SCHEMA.md    — pattern template format docs
# .artery/patterns/            — learned patterns (studio IP)
# .artery/retrospectives/      — delivery history
# .artery/recommendations/     — actionable change proposals
# .artery/plans/               — task breakdowns (reference)
```

---

## 13. Integration Points

### With Claude Code

The orchestrator runs **inside Claude Code** as the Studio Director agent. It uses:

- `--agent` flag to spawn specialist agents for each phase/task
- `EnterWorktree` / `ExitWorktree` tools for parallel isolation
- `TaskCreate` / `TaskGet` / `TaskUpdate` for internal task tracking
- `Agent` tool (sub-agent invocation) for delegating to specialists
- Existing hooks fire automatically (format-on-save, type-check, guard sensitive files)

### With OpenClaw (Internal Tooling)

OpenClaw is the internal AI gateway/orchestration platform used by {{STUDIO_NAME}} (see [openclaw.ai](https://docs.openclaw.ai)). For remote/automated execution:

- `sessions_spawn` with `runtime: "acp"` to invoke Claude Code agents (see [OpenClaw ACP docs](https://docs.openclaw.ai))
- `agentId` set to the specific agent for each task
- State file read/written via file tools between spawns
- Cron jobs for scheduled feature delivery (e.g., nightly tech debt runs)

> **Note:** If your setup does not include OpenClaw, substitute an equivalent session-spawn API from your chosen runner. The task prompt should still include only the context envelope contents.

### With GitHub

- PRs created via the existing `/project:git:pr-create` skill
- GitHub Copilot added as a PR reviewer (configured per-repo)
- GitHub Actions CI to be configured to run on every PR (planned — not yet in this repo)
- Feature design docs committed to the repo (new — `docs/features/`)

### With Existing Workflows

**Critical: nothing breaks.** The orchestrator is an addition, not a replacement:

- {{USER_NAME}} can still invoke any agent directly (`/agent:tech-lead "review this PR"`)
- All existing skills, hooks, and rules continue to work unchanged
- The orchestrator is opt-in per feature — not a mandatory wrapper
- Agents don't need to know about the orchestrator to function independently

---

## 14. Migration Path

### Phase A: Foundation (Week 1)

**Goal:** Workflow skills + state file format. No automation yet — {{USER_NAME}} runs the workflow manually using skills.

**Deliverables:**
1. Create `.artery/config.json` with default settings
2. Write the 6 new workflow skills (explore, task-breakdown, execute-task, tdd, verify-spec, resume)
3. Add `.artery/` directory structure
4. Update CLAUDE.md with orchestration section
5. Update README.md with workflow documentation

**Value:** Even without automation, the workflow skills enforce structure. {{USER_NAME}} can invoke `/project:workflow:explore` to start the Socratic brainstorming, then `/project:workflow:task-breakdown` for planning. The process is standardised even if the sequencing is still manual.

### Phase B: State Machine (Week 2)

**Goal:** The Studio Director can read/write state and route work between phases.

**Deliverables:**
1. Add orchestration mode to the Studio Director agent prompt
2. Implement state file read/write in the `resume` skill
3. Add phase transition logic (with quality gate checks)
4. Test on a real feature (e.g., Fleet Log Task 3: Vehicle CRUD)

**Value:** The Studio Director becomes a proper orchestrator. {{USER_NAME}} says "build vehicle CRUD" and the system walks through explore → plan → execute → verify, requesting approval at checkpoints.

### Phase C: Parallel Execution (Week 3)

**Goal:** Wave-based task execution with git worktrees.

**Deliverables:**
1. Implement dependency graph parsing in the task-breakdown skill
2. Add worktree management to the execute-task skill
3. Configure concurrency limits in `.artery/config.json`
4. Test parallel execution on a multi-task feature

**Value:** Speed multiplier. Independent tasks run concurrently instead of serially.

### Phase D: Learning Loop (Week 4)

> **Status:** ✅ Delivered (2026-04-11)

**Goal:** Post-delivery retrospectives and pattern extraction.

**Deliverables:**
1. ✅ Retrospective workflow skill (`.claude/commands/workflow/retrospective.md`) — triggered on feature completion
2. ✅ Pattern template schema (`.artery/PATTERN-SCHEMA.md`) — documents the JSON format
3. ✅ Seed retrospectives from Fleet Log deliveries (vehicle-search, service-search, job-cards)
4. ✅ Seed patterns from Fleet Log deliveries (search-with-filtering, prisma-crud, status-state-machine)
5. ✅ Seed recommendations compiled from all Copilot review findings
6. ✅ Pattern lookup wired into task-breakdown skill (Step 0)
7. ✅ Pattern gotchas surfaced in execute-task context envelope
8. ✅ Retrospective step added to Studio Director complete phase
9. ✅ Learning config section added to `.artery/config.json`
10. ✅ Section 11 of this document updated with concrete implementation details

**Value:** The system gets smarter over time. Past deliveries inform future planning. The third search feature is faster and higher quality than the first because agents know the traps.

**Bootstrapped from:** 4 Fleet Log deliveries (vehicle-search PR #17, service-search PR #18, customer-search + job-cards PR #19) — 20 Copilot review comments, 7 actionable recommendations extracted.

---

## 15. Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| **Orchestration overhead exceeds benefit for small tasks** | High | Medium | Provide "autonomous mode" that skips explore/plan for simple tasks. Keep manual invocation as fallback. |
| **Context envelopes miss critical files** | Medium | High | Task breakdown explicitly lists input files. Verify skill checks for missing imports/references. Include a "context request" mechanism where agents can ask for additional files. |
| **Parallel agents create merge conflicts** | Medium | Medium | Git worktrees isolate file systems. For unavoidable shared files (schema.prisma), serialise those tasks. |
| **Agent quality degrades under orchestration** | Low | High | Fresh context per task is the primary defence. Monitor retry rates as an early warning. |
| **State file corruption** | Low | Medium | Write state atomically (write to temp file, rename). Archive on completion. State is recoverable from git history. |
| **Over-engineering: building framework instead of shipping features** | High | High | Phase A delivers value in 1 week with just workflow skills. Stop if the framework isn't earning its keep. Always ask: "is this helping ship features faster?" |
| **Claude Code agent timeouts on complex tasks** | Medium | Medium | Micro-tasks target 15-30 min. If an agent times out, it's a signal the task was too large — split it. |
| **{{USER_NAME}} becomes bottleneck at approval gates** | Medium | Medium | Autonomous mode available for trusted patterns. Approval gates are configurable per feature. |

---

## Appendix: GSD-2 vs Superpowers Comparison

This section documents what was taken from each framework and what was deliberately left out.

### Taken from GSD-2

| Feature | How We Use It | Why |
|---------|--------------|-----|
| **Discuss → Plan → Execute → Verify lifecycle** | Our 4-phase workflow matches this exactly | Proven structure that prevents context rot |
| **State machine on disk** | `.artery/state.json` | Resumable, inspectable, recoverable |
| **Thin orchestrator / fat executors** | Studio Director routes; specialists execute | Matches our existing team structure |
| **Wave-based parallelism** | Dependency graph → concurrent waves | Natural fit for frontend/backend parallel work |
| **Fresh context per phase** | Context envelopes with only relevant files | The single biggest quality lever |
| **Skill Creator concept** | Pattern library + retrospectives | Adapted to our "learn from deliveries" model |

### Taken from Superpowers

| Feature | How We Use It | Why |
|---------|--------------|-----|
| **Socratic brainstorming** | Explore phase — structured questions before design | Catches assumptions early |
| **Micro-task planning (2-5 min units)** | Adapted to 15-30 min tasks (our agents handle more context) | Atomic, testable units of work |
| **TDD enforcement (RED-GREEN-REFACTOR)** | Workflow skill that checks test files exist | Code quality through structure, not willpower |
| **Two-pass code review** | Verify phase — spec compliance + code quality | Mirrors how experienced engineers review |
| **Git worktree isolation** | Parallel tasks operate in separate worktrees | Prevents file conflicts during concurrent execution |
| **Mandatory quality gates** | Gates between every phase + per-task checks | The right thing is the default thing |

### Deliberately Left Out

| Feature | Framework | Why Excluded |
|---------|-----------|-------------|
| **GSD-2 as a standalone CLI** | GSD-2 | We don't need a separate CLI — the orchestration lives inside the agent system (Studio Director + skills). Adding a CLI creates a maintenance burden and a context-switching cost. |
| **Superpowers' "delete code written before tests"** | Superpowers | Too aggressive for our workflow. We enforce TDD through the skill (check tests exist), but don't delete valid code. Trust + verify > punish. |
| **Fully autonomous mode by default** | Both | {{USER_NAME}} is learning and building expertise. Human checkpoints are valuable — not because the system can't proceed, but because {{USER_NAME}} wants to understand and grow. Autonomy is opt-in. |
| **Generic executor agents** | GSD-2 | GSD uses generic "executor" sub-agents. We have specialists. Our routing is richer — the right agent for the right task, not a one-size-fits-all executor. |
| **Plugin marketplace** | Superpowers | Over-engineering for a single-studio setup. Skills are just markdown files in the repo. |

---

## Next Steps

1. ~~**{{USER_NAME}} reviews this document** — amend, challenge, approve~~ ✅ Approved 2026-04-03
2. ~~**Phase A starts** — workflow skills are the foundation~~ ✅ Delivered (PR #6, merged 2026-04-09)
3. ~~**Test on Fleet Log** — first orchestrated delivery~~ ✅ Vehicle Search (PR #17, 2026-04-09) — see Appendix B
4. ~~**Phase B** — Studio Director orchestration mode~~ ✅ Delivered + validated (PR #9, fleet-management PR #18)
5. ~~**Phase C** — Parallel execution (wave-based worktrees, multi-feature support)~~ ✅ Delivered (PR #10, merged 2026-04-10)
6. ~~**Phase D** — Learning loop (retrospectives, pattern extraction)~~ ✅ Delivered (PR #12, merged 2026-04-11)
7. **Phase E** — Debugging feature with specialised tooling ({{USER_NAME}}'s idea) - planned for next month
8. **Iterate** — this design evolves as we learn what works (see Appendix B for first round of learnings)

---

## Appendix B: Lessons from First Orchestrated Delivery (Vehicle Search, 2026-04-09)

Fleet Log PR #17 was the first feature built using the Phase A workflow skills. 7 tasks across 3 waves, fully orchestrated. Here's what we learned:

### What Worked Brilliantly

1. **The explore phase produced a design doc that agents could actually follow.** Numbered design decisions, a precise Prisma query shape, and explicit scope boundaries meant agents didn't have to guess. The design cited prior art (`AnalyticsDateFilter.tsx`) so agents had concrete patterns to match.

2. **AC ↔ Task traceability.** The task breakdown included a full matrix mapping 21 design ACs to tasks and verification methods. This caught coverage gaps during planning, not during review.

3. **Extracting testable logic from framework code.** `buildVehicleWhereClause` was pulled into `src/lib/vehicle-search.ts` instead of being inlined in the RSC page. This made the security-critical logic (tenant isolation) unit-testable without an RSC harness — the single best architectural decision in the feature.

4. **Enabling tasks as explicit Wave 1 items.** The project had no component testing infrastructure. Task-003 ("Add RTL + jsdom") was a deliberate enabling task that ran in parallel with code tasks, so Wave 2 agents could write component tests without hitting missing infrastructure.

5. **Test quality.** 39 new tests including a cross-tenant IDOR guard, a Risk #8 round-trip test, and component interaction tests with debounce timers. The agents took testing seriously because the ACs demanded specific test scenarios.

### What Broke / What We Fixed

1. **Worktree glob pollution.** Vitest/ESLint/tsc scanned into worktree directories. Fixed by recommending sibling worktrees outside the repo tree. Documented exclusion lists for in-repo fallback.

2. **Worktree branch provisioning from main.** `git worktree add` without specifying the feature branch defaults to `main`. Both Wave 2 agents had to `git reset --hard` before starting. Fixed by updating `task-breakdown` to show correct `git worktree add -b ... feat/<branch>` syntax.

3. **Prisma generate not shared between worktrees.** Each worktree needs its own `npx prisma generate`. Added to `execute-task` Step 1b.

4. **Agents can't clean up their own worktree.** They're standing in it. Added cleanup responsibility to the `resume` skill (orchestrator's job).

### Copilot Review Caught Real Bugs

All 3 Copilot review comments on the PR were legitimate:
- Zod validation ordering: `customerId` transform ran after `.cuid()`, causing empty strings to fail validation and drop the entire safeParse
- Stale closure in debounce effect: pending timeout could fire with old `customerId` prop after customer filter changed
- Whitespace normalisation gap: multi-space registrations (`"KV21   XYZ"`) wouldn't match stored single-space form

**Lesson:** Copilot review is a genuine quality gate, not theatre. The verify-spec skill should flag that Copilot comments need to be addressed.

### Metrics

- **Design → PR:** ~2 hours wall-clock (explore + plan + 3 waves + verify)
- **Tasks:** 7 (4 parallel in Wave 1, 2 parallel in Wave 2, 1 verification)
- **Tests added:** 39 across 3 test files
- **ACs covered:** 21/21
- **Lines changed:** +2700 / -63

---

*This document is studio IP. It defines how {{STUDIO_NAME}}'s AI team operates — the playbook that turns a collection of agents into a coordinated delivery engine.*
