# Agent-Studio

> An open framework for orchestrated AI delivery teams.

Agent-Studio is a working framework for running an AI-powered software studio. It ships the agent definitions, workflow skills, schemas, and orchestration engine you need to take a feature from a vague idea through discovery, design, planning, parallel execution, verification, and a merged pull request — with quality gates that catch real bugs at every stage.

The agents are pure Markdown prompts, the orchestration is shell + JSON, and the whole thing runs inside [Claude Code](https://claude.ai/code) (or any compatible sub-agent runtime). No proprietary runtime, no SaaS dependency, no lock-in.

## What it gives you

- **A virtual operating team** — Studio Director, Solutions Architect, Tech Lead, Product Manager, Senior Frontend / Backend / DevOps / Fullstack engineers, plus Delivery Orchestrator. Two layers: studio (strategy) and engineering (execution).
- **A delivery engine** — explore → plan → execute → verify → complete, with parallel wave execution via git worktrees, fix loops with Copilot review integration, and pillar-aware architectural routing.
- **A learning loop** — every delivery produces a retrospective; recurring lessons get codified as patterns; future deliveries pick up patterns automatically and surface their gotchas to specialists.
- **A pluggable memory layer** — orchestration state, plans, patterns, and retrospectives flow through a single memory provider interface. v1 ships a file-system provider. The interface is open: SQLite, Redis, Postgres, or anything else can slot in.

## Project status

Agent-Studio is **early but battle-tested**. It was extracted from the internal framework that drove dozens of real feature deliveries across multiple production codebases. The core engine, the workflow skills, and the agent prompts have been refined through repeated retrospective cycles. The OSS surface (this repo) is new — expect rough edges in the setup story while we polish.

## Quick start

```bash
# Clone
git clone https://github.com/{{USER_HANDLE}}/agent-studio
cd agent-studio

# Run setup — infers your name + email from git config and templates the agent files
./scripts/setup.sh

# Optional: bring up the dev memory backends (Redis, Postgres) for testing future providers
docker compose -f docker-compose.dev.yml up -d

# Open in Claude Code (or your compatible sub-agent runtime)
# The agents in .claude/agents/ are auto-discovered.
```

The setup script is interactive but accepts non-interactive flags — see `./scripts/setup.sh --help`.

If you want the agents wired into Claude Code's user-scope config (`~/.claude/`), there's an optional symlink helper:

```bash
./scripts/install.sh
```

This replaces the directories in `~/.claude/{agents,commands,hooks,rules,skills}` with symlinks pointing into this repo, so edits land instantly. Safe to skip if you'd rather copy by hand or use Claude Code's project-scope discovery.

## What's in here

| Directory                         | Purpose                                                                                          |
| --------------------------------- | ------------------------------------------------------------------------------------------------ |
| `.claude/agents/`                 | Sub-agent definitions (YAML frontmatter + system prompts)                                        |
| `.claude/commands/`               | Workflow skills (`/workflow:explore`, `/workflow:task-breakdown`, `/workflow:verify-spec`, etc.) |
| `.claude/hooks/`                  | Lifecycle hooks: shell scripts + settings template for automation                                |
| `.claude/rules/`                  | Scoped coding standards: auto-loaded per file type                                               |
| `.claude/skills/`                 | Auto-detected Claude Code skills (matched by task, not invoked)                                  |
| `.github/prompts/`                | GitHub Copilot prompt files (mirrors of Claude commands)                                         |
| `.github/copilot-instructions.md` | Shared baseline for all Copilot interactions                                                     |
| `.artery/`                        | Orchestration runtime: config, schemas, patterns, retrospectives                                 |
| `scripts/`                        | `setup.sh` and the memory-provider shell helpers (`lib/memory.sh`)                               |
| `docs/`                           | Design docs, intake process, memory-provider spec, retrospective archive                         |
| `docker-compose.dev.yml`          | Optional Redis + Postgres test resources for memory-provider development                         |

## The team

### 🏢 Studio layer (strategy)

| Role                           | When to use                                                                                                                             |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------- |
| **Studio Director**            | Phase 1 Discovery only — translate vague client idea into a Discovery Brief                                                             |
| **Solutions Architect**        | Pre-sales scoping, full Solution Design Documents, and (in Delivery Advisory mode) one-page Technical Decision Records during fix loops |
| **Product Manager**            | User stories, acceptance criteria, scope tradeoffs                                                                                      |
| **Legal & Compliance Advisor** | GDPR / industry regulation mapping; pulled in for any decision touching the security pillar                                             |
| **Financial Controller**       | Costing, GBP pricing, engagement P&L, invoicing, SaaS unit economics                                                                    |
| **Head of Growth**             | UK go-to-market, case studies, vertical campaigns, lead generation                                                                      |

### ⚙️ Engineering layer (delivery)

| Role                         | When to use                                                                                                                               |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| **Delivery Orchestrator**    | Owns the explore → plan → execute → verify → complete state machine; routes work to specialists; manages fix loops                        |
| **Tech Lead**                | Architecture decisions, ADRs, system design, PR reviews focused on design and maintainability, library/tool evaluations, tech debt triage |
| **Senior Frontend Engineer** | Next.js / React / TypeScript / shadcn-ui / Tailwind work; rendering strategy decisions; Core Web Vitals                                   |
| **Senior Backend Engineer**  | NestJS / GraphQL / Prisma / MongoDB / auth flows; API envelope discipline                                                                 |
| **Senior DevOps Engineer**   | AWS / Terraform / CI/CD pipelines / cost optimisation                                                                                     |
| **Fullstack MERN Engineer**  | End-to-end MERN feature work; Mongoose deep knowledge                                                                                     |

The team list is a starting point. Edit, add, or remove agents to fit your studio.

## Operating modes

Agent-Studio runs in three modes (selected by the Delivery Orchestrator at intake):

1. **Onboarding** — first feature on a new project; spends time on architectural fit and conventions.
2. **Studio Mode** — full pipeline (explore → plan → execute → verify) for new features with non-trivial design surface.
3. **Sprint Mode** — pattern-matched fast execution for features that closely resemble a known pattern in `.artery/patterns/`.

See [`docs/ORCHESTRATION-DESIGN.md`](./docs/ORCHESTRATION-DESIGN.md) for the full design.

## How to use

Two agents are the usual front doors; everything else is invoked by them, reached as a one-off skill, or — when you know exactly which specialist you need (Solutions Architect, Product Manager, etc.) — `@`-mentioned directly.

- **Studio Director** — strategy & intake. Give it a vague idea; it runs Phase 1 Discovery and writes a **Discovery Brief** to `docs/intake/<slug>/DISCOVERY-BRIEF.md`.
- **Delivery Orchestrator** — delivery. Give it a feature brief (ideally with the Discovery Brief path); it drives the whole pipeline — explore → plan → execute → verify → PR — delegating to specialists and pausing at approval gates.

**Invoking an agent (Claude Code):** type `@` and pick the agent from the typeahead — e.g. `@studio-director …` or `@delivery-orchestrator …`. The `@`-mention chooses _which_ agent runs; the rest of your message becomes its task.

### Drive a feature end to end

1. **(New project) Run discovery** — `@`-mention the Studio Director:

   > @studio-director Run Phase 1 Discovery for a meal-planning app for busy parents.

   Answer its questions; it produces the Discovery Brief.

2. **Hand off to delivery** — `@`-mention the Delivery Orchestrator:

   > @delivery-orchestrator Start feature delivery for taste-profile-onboarding on foodie-social.
   > Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md

3. **Approve the gates** — it pauses for your sign-off at **Design** (after explore), **Plan** (after task breakdown), and **PR** (after verify). Reply `approve`, or request changes and it loops back. _(Sprint Mode auto-approves Design and Plan — only the PR gate remains.)_

4. **Merge the PR** — specialists implement wave-by-wave in isolated worktrees, the Tech Lead verifies, Copilot reviews. You get a PR.

### Resume an interrupted run

```
/workflow:resume <slug>
```

…or `@delivery-orchestrator resume <slug>`. It reads the state file, works out the next action, and continues.

### One-off skills (no orchestration)

When you don't need the full pipeline:

| You want to…                | Run                      |
| --------------------------- | ------------------------ |
| Record an architecture call | `/planning:adr`          |
| Review a branch or PR       | `/review:code-review`    |
| Debug a failure             | `/review:debug`          |
| Plan a safe DB migration    | `/planning:db-migration` |
| Write a conventional commit | `/git:commit`            |

Full intent → command map: [`CLAUDE.md` § Quick Reference](./CLAUDE.md#quick-reference--which-command-to-use).

> **Note:** you don't invoke `/workflow:explore`, `/workflow:task-breakdown`, `/workflow:execute-task`, or `/workflow:verify-spec` by hand — the Delivery Orchestrator runs those as pipeline stages. Reach for them directly only when debugging the pipeline itself.

## The memory layer

Orchestration state, plans, patterns, and retrospectives all flow through a single memory provider interface (`scripts/lib/memory.sh`). The shape is intentionally simple: `get`, `put`, `delete`, `list` against a namespace + key.

| Concern                                                                    | v1 Provider | Future providers                          |
| -------------------------------------------------------------------------- | ----------- | ----------------------------------------- |
| Runtime state (`.artery/state.json`, or `state-<slug>.json` multi-feature) | File system | SQLite, Redis, Postgres                   |
| Plans (`.artery/plans/*.json`)                                             | File system | Same as state, or git-only                |
| Patterns (`.artery/patterns/*.json`)                                       | File system | Shared remote DB for cross-team libraries |
| Retrospectives (`.artery/retrospectives/*.md`)                             | File system | Same as patterns                          |

The interface contract is in [`docs/MEMORY-PROVIDERS.md`](./docs/MEMORY-PROVIDERS.md). The dev `docker-compose.dev.yml` brings up a Redis and a Postgres so contributors can develop against a real backend before the v2 providers land.

## Documentation

| Doc                                                                                                            | What it covers                                                                                     |
| -------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| [`docs/ORCHESTRATION-DESIGN.md`](./docs/ORCHESTRATION-DESIGN.md)                                               | The full delivery engine — phases, state machine, parallel execution, fix loops                    |
| [`docs/INTAKE-PROCESS.md`](./docs/INTAKE-PROCESS.md)                                                           | Phases 1–5: vague idea → Discovery Brief → shipped MVP                                             |
| [`docs/MEMORY-PROVIDERS.md`](./docs/MEMORY-PROVIDERS.md)                                                       | Memory-provider interface contract + how to add a new provider                                     |
| [`docs/AGENT-OPERATING-FRAMEWORK.md`](./docs/AGENT-OPERATING-FRAMEWORK.md)                                     | First principles: how agents perceive, act, and remember                                           |
| [`docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md`](./docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md) | The pillar-based routing policy that decides when SA vs orchestrator vs specialist owns a decision |
| [`docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md`](./docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md)               | Why strategy and orchestration live in different agents                                            |

## Customising

The shipped agent prompts encode an opinionated tech stack (Next.js + NestJS + Prisma + AWS + Terraform). That is the example stack the framework's authors used to build it — **it is not prescriptive**. Every agent prompt is yours to edit. Common customisations:

- **Swap the canonical stack** — edit the `Canonical Stack` table in `.claude/agents/solutions-architect.md` to your stack.
- **Add agents** — drop a new `.md` file in `.claude/agents/` with the same YAML frontmatter shape.
- **Skip the studio layer** — if you don't run a client-services business, delete the studio agents and use only the engineering layer.
- **Change the memory backend** — implement a new provider following [`docs/MEMORY-PROVIDERS.md`](./docs/MEMORY-PROVIDERS.md).

## Contributing

See [`CONTRIBUTING.md`](./CONTRIBUTING.md). Quick version: open an issue first for non-trivial work, write a retrospective in `.artery/retrospectives/` for any new pattern your contribution introduces, and run `./scripts/setup.sh --check` before pushing.

## Licence

[MIT](./LICENSE).

## Acknowledgements

Agent-Studio was extracted from the internal framework of an AI-augmented software studio. The patterns, retrospectives, and design decisions in this repo represent real lessons from real deliveries. Worked examples reference projects called _NewsPulse_ and _Fleet Log_ — those are the framework's own development testbeds, kept as concrete teaching material rather than abstracted away.
