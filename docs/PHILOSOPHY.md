# Philosophy

> Agent-Studio is intentionally opinionated. The opinions are ours, surfaced for you to inspect and adapt — not handed down as a standard.

This doc explains the position behind the framework. Read it before you fight the prompts.

---

## We have opinions, and we tell you which

Every strong opinion in this repo earned its place through a real delivery. The opinions are not abstract preferences — each one closes a failure mode that bit a previous shipment, and most of them have a backing retrospective in `.artery/retrospectives/`.

The shipped opinions, with their origins:

| Opinion | Where it lives | Why |
|---|---|---|
| **API envelope pattern** (`{ data, error, meta }`) | [`.claude/agents/senior-backend-engineer.md`](../.claude/agents/senior-backend-engineer.md), [`.claude/agents/tech-lead.md`](../.claude/agents/tech-lead.md) | Consistent error handling, predictable client code, easier global filters. |
| **No `any` types** | All engineering agents (see [`.claude/agents/`](../.claude/agents/)) | An `any` in a resolver propagates to every consumer of that response. Strict types catch real bugs at compile time. |
| **Co-located tests** | [`.claude/rules/testing.md`](../.claude/rules/testing.md) | Tests next to source survive refactors and renames; separate `__tests__/` directories drift and rot. |
| **Semantic RTL queries** (`getByRole` first, `getByTestId` last) | [`.claude/rules/testing.md`](../.claude/rules/testing.md), [`.claude/agents/senior-frontend-engineer.md`](../.claude/agents/senior-frontend-engineer.md) | Tests that mirror how users (and assistive tech) actually find elements catch regressions in accessibility, not just markup. |
| **Server-first rendering** (RSC default, `'use client'` only when needed) | [`.claude/agents/senior-frontend-engineer.md`](../.claude/agents/senior-frontend-engineer.md) | Smaller bundles, less hydration cost, fewer hydration mismatches. |
| **Structured logging at boundaries** | [`.claude/agents/senior-backend-engineer.md`](../.claude/agents/senior-backend-engineer.md) | The 2 a.m. incident debugger shouldn't have to grep `console.log`. |
| **Pillar-aware architectural routing** (8 pillars, security has no escape hatch) | [`.claude/agents/delivery-orchestrator.md`](../.claude/agents/delivery-orchestrator.md), [`docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md`](./reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md) | Closed a recurring failure mode: orchestrators making security-adjacent calls that should have routed to the Solutions Architect. |
| **Co-signed contracts between agents** (TDR shape, fix-list shape, task envelope) | [`.claude/agents/solutions-architect.md`](../.claude/agents/solutions-architect.md), [`.claude/agents/tech-lead.md`](../.claude/agents/tech-lead.md), [`.claude/commands/workflow/`](../.claude/commands/workflow/) | Specialists need first-class structured inputs (`pillars`, `driftSurfaces`, `gotchas`, `qualityBar`, `adversarialCases`), not free-form `notes` blobs. The retrospectives in [`.artery/retrospectives/clustering-refactor.md`](../.artery/retrospectives/clustering-refactor.md) and [`.artery/retrospectives/vehicle-search.md`](../.artery/retrospectives/vehicle-search.md) show what happens when context collapses into prose. |
| **Patterns are first-class artefacts** (`.artery/patterns/*.json`) | [`.claude/commands/workflow/task-breakdown.md`](../.claude/commands/workflow/task-breakdown.md), [`.claude/commands/workflow/retrospective.md`](../.claude/commands/workflow/retrospective.md) | Every pattern records `gotchas` that future tasks inherit verbatim and a `qualityChecklist` that becomes additional ACs. Lessons that aren't structured don't reach the next delivery. |
| **British English** | All agent prompts (see [`.claude/agents/`](../.claude/agents/)) | One studio voice; pick yours and stay consistent. |

There are more. Read the agent prompts with the `Rules & Guardrails` sections in mind — those are the operational opinions.

## We are not a standard

Agent-Studio is not RFC-anything. There is no "official" way to run an AI delivery team. We're not trying to win a normalisation battle — we're trying to ship a framework that works for the studios that share these opinions, and to make it easy to fork for studios that don't.

In particular:

- **Forks that disagree are first-class citizens.** If your studio has a different stack, a different test convention, a different routing policy — fork the framework, edit the agent prompts, and ship. Your fork is not "wrong"; it's a different studio's framework.
- **There is no compatibility commitment to upstream.** We won't break your fork on purpose, but we also won't constrain ourselves to keep it merge-clean. The prompts are working text; they evolve.
- **Patterns and retrospectives are studio IP.** The shipped `.artery/patterns/` and `.artery/retrospectives/` are *our* IP, included as worked examples. Your patterns will be different. The framework is the *shape* — the named files, the schemas, the workflow skills — not the contents.

If you've ever been frustrated by a "neutral" framework that was actually opinionated underneath, that's the failure mode we're trying to avoid. We'd rather be visibly wrong than invisibly wrong.

## Where to push back

There are four override points. Use whichever fits the change you want to make.

### 1. Agent prompts — edit them

Every file in `.claude/agents/` is a Markdown prompt with a YAML frontmatter. They're meant to be edited.

The framework's authors' opinions show up most concretely in:

- **`solutions-architect.md`** — the *Canonical Stack* table is explicitly an example. Replace the rows with your stack; the rest of the prompt continues to work. The "✏️ Edit me" header marks this clearly.
- **`tech-lead.md`** — the *Rules & Guardrails* section is the heart of the project's quality discipline. Disagree with a rule? Delete it. Add your own.
- **`senior-frontend-engineer.md` / `senior-backend-engineer.md` / `senior-devops-engineer.md`** — stack-specific knowledge sections. Swap to your stack's conventions, or scrap the agent and write a new one.
- **`docs/STUDIO-CONTEXT.md`** — the example portfolio is yours to replace. Keep the section headings; the agents reference them.

When you edit, **leave the failure-mode comments in place.** "We added this rule because X happened" is the institutional memory of the framework. If you change the rule, change the comment to record *why your studio decided differently*.

### 2. Workflow skills — replace them

`.claude/commands/workflow/*` are the orchestration phases. The shipped set includes `explore`, `task-breakdown`, `execute-task`, `tdd`, `verify-spec`, `retrospective`, and `resume` — each a self-contained skill. (Run `ls .claude/commands/workflow/` to see what's currently there; the set evolves.)

If you don't run TDD-first or you hate Shape Up's pitch format, the skills are yours to rewrite. The Delivery Orchestrator references them by name, so as long as you keep the names (or update the orchestrator's references), the engine continues to work.

### 3. Patterns — curate your own

`.artery/patterns/*.json` files are pattern definitions matched at task-breakdown time. The shipped patterns came from the framework authors' deliveries and may or may not apply to your stack.

- **Delete patterns** that don't match your work. They will only mismatch feature briefs.
- **Add patterns** as your retrospectives generate them. The retrospective skill writes new patterns when the threshold (`learning.patternCreationThreshold` in `.artery/config.json`) is met.
- **Edit pattern `gotchas` and `qualityChecklist`** — those are the operational lessons that flow into every implementing task.

### 4. Memory provider — swap the backend

The memory layer is behind a single shell-helper interface (`scripts/lib/memory.sh`). v1 ships file-system; SQLite, Redis, and Postgres are planned via the same dispatcher. See [`docs/MEMORY-PROVIDERS.md`](./MEMORY-PROVIDERS.md).

If your studio runs multi-machine or wants patterns shared across teams, the memory provider is where you make that change — once, in one file, without touching the agent prompts.

## What we will refuse to merge

The corollary to having opinions is that some PRs will not land. Specifically:

- **"Make it neutral" PRs.** Any change whose stated goal is to remove opinionation will be closed. The framework's value is *that* it's opinionated; "configurable" alternatives that defer every decision to the user defeat the purpose. Fork is the right move.
- **Cosmetic prompt rewrites without a named failure mode.** Agent prompts are working text; small wording changes need a reason. "Reads better" is not a reason; "closes the failure mode I hit on X delivery" is.
- **Removing rules from `Rules & Guardrails` sections** without a retrospective explaining why. Rules earn their place; they leave the same way.
- **New top-level dependencies.** The framework runs on shell + JSON deliberately. New dependencies need a hard justification (the memory-provider abstraction is the only place we expect non-trivial dependencies — and they live behind the helper interface, not in the framework core).

We'll cheerfully merge:
- New patterns with backing retrospectives.
- New memory providers implementing the interface contract.
- Bug fixes in the engine, the helpers, or the agent prompts.
- New agents covering stacks the shipped framework doesn't (Python/FastAPI, Go, Rust, etc.).
- Documentation that closes a "I read this and got confused" gap.

See [`CONTRIBUTING.md`](../CONTRIBUTING.md) for the practical version of this.

## Why we wrote this down

Frameworks that pretend to be unopinionated mislead their users. The hidden opinions are still there — they're just not surfaced where the user can see and override them. We'd rather be blunt about the position so the framework's good fit is obvious to the people it suits, and so the people it doesn't suit can fork early and cheaply.

If you find yourself wanting to argue with this document — that's the signal that your studio's needs are different from ours. Fork. Edit. Ship. We'll cheer you on.
