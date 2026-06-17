# CLAUDE.md — Project Constitution

This is the **{{STUDIO_NAME}} agents** repo: shared configuration for Claude Code sub-agents and GitHub Copilot agents. It defines the full virtual operating team for the {{STUDIO_NAME}} studio — spanning engineering delivery, business strategy, and studio operations.

Each agent exists in two forms:

- **Claude Code** — `.claude/agents/*.md` (YAML frontmatter + system prompt)
- **VS Code Copilot** — picks up the Claude agents from `.claude/agents/` directly (no separate `.github/agents/` needed)

## Agent Roster

### 🏢 Studio & Business Layer

| Agent                      | Role                                                                    | Status    |
| -------------------------- | ----------------------------------------------------------------------- | --------- |
| `studio-director`          | Strategy, project intake (Phase 1 Discovery), positioning, go-to-market | ✅ Active |
| `solutions-architect`      | Pre-sales scoping, solution design (Phase 2), Delivery Advisory Mode    | ✅ Active |
| `financial-controller`     | Project costing, pricing, P&L, invoicing                                | ✅ Active |
| `legal-compliance-advisor` | Regulatory mapping, GDPR, CQC, FCA, IP                                  | ✅ Active |
| `head-of-growth`           | GTM execution, case studies, content, lead gen                          | ✅ Active |

### 👷 Engineering Delivery Layer

| Agent                      | Role                                                                                                                  | Status    |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------- | --------- |
| `delivery-orchestrator`    | Orchestrated feature delivery (Phases 4–5) — state machine, approval gates, SA Delivery Advisory delegation, fix loop | ✅ Active |
| `product-manager`          | PRDs, user stories, feature specs, acceptance criteria (Phase 3)                                                      | ✅ Active |
| `tech-lead`                | Architecture, PR reviews, system design, tech debt                                                                    | ✅ Active |
| `senior-frontend-engineer` | Next.js, React, UI components, client state                                                                           | ✅ Active |
| `senior-backend-engineer`  | NestJS, GraphQL, Prisma, APIs, auth                                                                                   | ✅ Active |
| `senior-devops-engineer`   | Terraform, AWS, Docker, CI/CD, monitoring                                                                             | ✅ Active |
| `fullstack-mern-engineer`  | Full-stack feature work, e-commerce monorepo                                                                          | ✅ Active |

### Agent Memory Convention

| Memory Type | Agents                                                                                                                                       | Rationale                                                                                            |
| ----------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| `project`   | senior-frontend-engineer, senior-backend-engineer, senior-devops-engineer, fullstack-mern-engineer, tech-lead                                | Implementation agents track project-specific patterns, file layouts, and technical decisions         |
| `user`      | studio-director, solutions-architect, delivery-orchestrator, product-manager, head-of-growth, financial-controller, legal-compliance-advisor | Advisory and orchestration agents track user preferences, communication style, and strategic context |

When adding a new agent, assign `project` if it writes code or reviews implementations; assign `user` if it advises, scopes, or strategises.

## Quick Reference — Which Command to Use

```
Client idea (vague)  → Invoke `studio-director` for Intake Phase 1 (Discovery)
                       → produces docs/intake/<slug>/DISCOVERY-BRIEF.md
Scoping / solution   → Invoke `solutions-architect` for Intake Phase 2
Product breakdown    → Invoke `product-manager` for Intake Phase 3 (PRD)
Feature brief        → Invoke `delivery-orchestrator` — drives the pipeline:
                       /workflow:explore → /workflow:task-breakdown → /workflow:execute-task (×N) → /workflow:verify-spec → /git:pr-create
Bug fix              → /review:debug → /workflow:tdd → /git:commit
Architecture decision → /planning:adr
API contract design   → /planning:api-design
Code review           → /review:code-review
Tech debt assessment  → /review:tech-debt
Test planning         → /review:test-plan
Security audit        → /review:security-audit
Dependency health     → /review:dependency-audit
Accessibility check   → /review:accessibility
Performance profiling → /review:performance
DB schema change      → /planning:db-migration
New feature scaffold  → /planning:scaffold
Safe refactoring      → /review:refactor
Release changelog     → /git:release-notes
Incident post-mortem  → /review:incident
Doc generation        → /review:docs-generate
Post-delivery learning → /workflow:retrospective
Resume interrupted work → /workflow:resume
```

For full orchestration (explore → verify), invoke the **Delivery Orchestrator** with a feature brief — it drives the pipeline automatically. For strategic / intake work, invoke the **Studio Director**.

**Which agent for which intent:**

- "Should we take on this project?" / "Does this fit our verticals?" / "What's our positioning?" → `studio-director`
- "Build feature X on project Y" / "Resume vehicle-search" / "Fix bug Z" → `delivery-orchestrator`
- "Design the architecture for..." / "Estimate effort for..." → `solutions-architect` (pre-sales mode)
- "Write a PRD for..." / "Define acceptance criteria for..." → `product-manager`

During active delivery, the Delivery Orchestrator routes architectural questions to the Solutions Architect in Delivery Advisory Mode automatically, and routes strategic concerns back to the Studio Director for Discovery Brief revision.

## Operating Modes & Flows

The studio runs three flows: **Onboarding** (new project intake, Phases 1–3), **Studio Mode** (complex feature delivery, Phases 4–5 with full explore), and **Sprint Mode** (well-understood work, Phases 4–5 without explore).

For the complete sequence diagrams, agent handoffs, artefacts exchanged, and invocation commands with optional variables, see:

- **`README.md` § Operating Modes & Agent Flows** — Mermaid diagrams and invocation reference
- **`docs/INTAKE-PROCESS.md`** — the five-phase pipeline end-to-end
- **`docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md`** — why strategy and delivery are separate agents
- **`docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md`** — the 8-pillar routing policy + Security no-escape-hatch rule

### The Discovery Brief — the handoff asset

Every project's strategic context lives in a single canonical artefact at `docs/intake/<slug>/DISCOVERY-BRIEF.md`. The Studio Director produces it in Phase 1 Discovery; the Delivery Orchestrator reads it first when invoked for scaffolding or feature delivery; SA and PM reference it as strategic anchor.

- **Required** for Phase 4 scaffold (new project) — a new project cannot be scaffolded without one
- **Recommended** for Phase 5 feature delivery — use if present, proceed without on legacy projects
- Template: `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`
- Ten named sections: opportunity, target user, value proposition, MVP scope, out-of-scope, success metrics, constraints, strategic fit, referenced assets, handoff notes for the orchestrator

## Shared Conventions

Every agent in this repo follows these rules. No exceptions. Because they are **always in context**, agents inherit these conventions — agent prompts must not restate them. See `docs/CONTEXT-ENGINEERING.md` for the studio's context- and token-efficiency doctrine.

### Language & Tone

- **British English** throughout — colour, behaviour, initialise, serialise, organisation
- Be direct and specific. No filler, no sycophancy
- Use technical terms precisely — don't simplify when the audience is an engineer

### TypeScript

- **Strict mode always** — `strict: true` in tsconfig, no escape hatches
- **No `any`** — use `unknown` + type guards, generics, or `satisfies` instead
- **No `as` type assertions** unless narrowing from `unknown` with a preceding runtime check
- **No `enum`** — use `as const` objects or union types
- **Prefer `interface` for object shapes**, `type` for unions/intersections/utilities
- **Explicit return types** on exported functions and public methods
- **No default exports** except Next.js pages/layouts (framework requirement)

### API Envelope Pattern

All HTTP/GraphQL responses use a consistent envelope:

```typescript
interface ApiResponse<T> {
  data: T | null;
  error: { code: string; message: string; details?: unknown } | null;
  meta?: { page?: number; limit?: number; total?: number; cursor?: string };
}
```

- Success: `{ data: T, error: null }`
- Failure: `{ data: null, error: { code, message } }`
- Never throw raw errors to clients — always wrap in the envelope
- GraphQL errors also follow this pattern in custom error formatting

### Conventional Commits

All commit messages follow [Conventional Commits](https://www.conventionalcommits.org/):

```
feat(auth): add Google OAuth refresh token rotation
fix(api): handle null cursor in paginated queries
chore(deps): bump prisma to 6.x
docs(readme): add deployment guide for App Runner
test(graphql): add resolver tests for user queries
refactor(ui): extract DataTable into shared component
```

- Scope is required for non-trivial changes
- Body explains _why_, not _what_ (the diff shows what)
- Breaking changes use `!` suffix: `feat(api)!: migrate to v2 envelope`

### Code Quality

- **No `console.log` in production code** — use structured logging (e.g., `pino`, `winston`, or NestJS `Logger`)
- **Tests required** for new features and bug fixes — Vitest for unit, React Testing Library for components, Jest where legacy exists
- **No commented-out code** in commits — use version control, not comments
- If **Husky pre-commit hooks** are configured in a project, don't bypass them.

### Formatting & Style

- Functional React components only — no class components
- Prefer named exports
- Co-locate tests: `feature.ts` → `feature.test.ts` (same directory)
- Use path aliases (`@/`) not deep relative imports

## MCP Servers

These MCP servers are available in Claude Code and should be used proactively:

| Server                | When to use                                                                                             |
| --------------------- | ------------------------------------------------------------------------------------------------------- |
| `sequential-thinking` | Complex architectural decisions, multi-step problem solving, debugging intricate issues                 |
| `context7`            | Looking up current library/framework docs — **always prefer this over training data** for API specifics |
| `shadcn`              | Installing or configuring shadcn/ui components, checking available components and variants              |
| `aws-docs`            | AWS service configuration, IAM policies, service limits, best practices                                 |
| `aws-core`            | AWS SDK operations, resource management                                                                 |
| `terraform`           | HCL syntax, resource definitions, module patterns, provider docs                                        |
| `filesystem`          | Scoped file access within the current repo/workspace                                                    |

**Rule:** When writing code that uses a library API, verify it against `context7` first. Don't hallucinate APIs from training data.

## Sub-Agents — When to Invoke Each

### Studio Director (`studio-director`)

Strategic / founder-operator agent. Owns **Intake Phase 1 (Discovery)** and produces the **Discovery Brief** — the canonical client-intent artefact that hands off to delivery.

Invoke when you need to:

- Run a Phase 1 Discovery conversation with a client (2–4 rounds)
- Produce a Discovery Brief at `docs/intake/<slug>/DISCOVERY-BRIEF.md`
- Evaluate whether to accept, decline, or reshape a project brief
- Define go-to-market strategy for a target vertical
- Prioritise between competing builds or opportunities
- Assess partnerships, alliances, or integration opportunities
- Position {{STUDIO_NAME}} for a client pitch or market segment
- Revise the Discovery Brief when the Delivery Orchestrator escalates a strategic concern mid-delivery

**Do not** invoke for: feature delivery, studio/sprint mode execution, resume requests, fix-loop management, worktree management. Those belong to `delivery-orchestrator`.

### Delivery Orchestrator (`delivery-orchestrator`)

Operational state-machine agent. Owns **Intake Phases 4–5** — scaffold and feature delivery. Drives the explore → plan → execute → verify → complete pipeline with approval gates, wave-based parallel execution, worktree management, and a fix loop.

Invoke when you need to:

- Scaffold a new project once the Discovery Brief is approved (Phase 4)
- Deliver a feature end-to-end from a brief or PRD story (Phase 5)
- Resume an interrupted workflow (`resume <slug>` or `/workflow:resume <slug>`)
- Implement a GitHub issue
- Orchestrate fixes for Copilot review comments on an open PR

**Preferred invocation shape** (with Discovery Brief reference):

```
Start Phase 5 feature delivery for taste-profile-onboarding on foodie-social.
Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md. PRD story: US-001.
```

The orchestrator reads the Discovery Brief first and records its path in `state.discoveryBrief`. If delivery reveals the strategic premise is wrong, it escalates back to the Studio Director rather than revising the brief itself.

**Hard constraints:**

- Does not write application code (rule 11)
- Does not make architectural decisions (rule 12) — routes to Solutions Architect in Delivery Advisory Mode
- Does not make strategic decisions (rule 13) — escalates to Studio Director

**Do not** invoke for: strategic questions, portfolio positioning, go/no-go decisions. Those belong to `studio-director`.

### Solutions Architect (`solutions-architect`)

Has two modes. Invoke for either:

**Pre-Sales / Discovery Mode** (default):

- Translate a client brief into a technical solution and architecture document
- Produce effort estimates with explicit assumptions and risk registers
- Select and justify the stack for a new engagement
- Shape a pitch (Shape Up style) with problem, appetite, solution, rabbit holes, and acceptance criteria
- Map compliance requirements (GDPR, CQC, FCA) to architectural decisions

**Delivery Advisory Mode** (during active orchestration):

- Respond to a mid-delivery architectural question from the Delivery Orchestrator (model swap, schema change, timeout value, algorithm choice, DESIGN.md decision amendment)
- Produce a 1-page Technical Decision Record (TDR) at `docs/features/<slug>/decisions/TDR-<NNN>.md` on the feature branch
- Do **not** produce a full 15-section Solution Design Document for these — the TDR format is deliberately small to work inside a fix loop (minutes, not hours)
- See `.claude/agents/solutions-architect.md` § Delivery Advisory Mode for the invocation envelope and output format

The Delivery Orchestrator routes to Delivery Advisory Mode via its **principle-based Architectural Routing Rules**: any _generative_ change (multiple viable options, non-obvious tradeoffs) goes to SA, regardless of pillar; _reactive_ changes (observation dictates the value) use the escape hatch — **except in the Security pillar, which has no escape hatch, ever**. Every decision is recorded in `state.decisions[]` with `pillars` (8-pillar multi-select: application, data, infrastructure, observability, security, ci-cd, integration, performance-cost) and `driftSurfaces`. See `.claude/agents/delivery-orchestrator.md` § Architectural Routing Rules and `docs/reviews/ARCHITECTURAL-ROUTING-POLICY-DESIGN.md`.

### Product Manager (`product-manager`)

Invoke when you need to:

- Write or refine a PRD, user story, or feature specification
- Define acceptance criteria for a feature
- Prioritise a backlog or compare feature tradeoffs
- Understand user impact or scope a feature's MVP vs full version
- Write release notes or changelog entries aimed at users

### Financial Controller (`financial-controller`)

Invoke when you need to:

- Turn a Solutions Architect effort estimate into a loaded delivery cost and a margin-protected GBP price
- Choose an engagement model (fixed-price, day-rate, retainer, SaaS) and set or apply the rate card
- Build or review engagement P&L, burn/runway, or deposit/milestone invoicing
- Model SaaS unit economics for a productised vertical

Provides internal commercial guidance, not regulated tax advice — material tax positions go to a qualified UK accountant. **Do not** invoke for contract drafting (→ `legal-compliance-advisor`) or effort estimation (→ `solutions-architect`).

### Legal & Compliance Advisor (`legal-compliance-advisor`)

Invoke when you need to:

- Map UK/EU regulatory obligations (UK GDPR/DPA 2018, CQC, FCA, NHS DTAC, ISO 27001, EU AI Act) to architectural controls
- Run a pre-engagement compliance audit or a DPIA-trigger check
- Flag contract and IP risk (liability caps, indemnities, controller/processor terms, open-source licences)
- Produce a Compliance Decision Record (CDR) during delivery

Always routed (with the Solutions Architect) on **Security-pillar** work — auth, PII, payment, encryption, deletion — which has no escape hatch. Provides guidance, not legal advice; formal matters go to a qualified UK solicitor.

### Head of Growth (`head-of-growth`)

Invoke when you need to:

- Produce a case study from a completed, permissioned build
- Plan a UK vertical campaign (NHS/social care, fintech, logistics) or a content/thought-leadership theme
- Shape lead generation, public-sector listings (G-Cloud / Digital Outcomes), or partner marketing
- Draft GTM assets and messaging

Executes the Studio Director's strategy (does not set it); verifies technical claims with the `solutions-architect` and clears PECR / ASA / logo permissions with the `legal-compliance-advisor`.

### Tech Lead (`tech-lead`)

Invoke when you need to:

- Make an architectural decision (new service, database choice, caching strategy)
- Review a PR for design, patterns, and maintainability (not just correctness)
- Triage tech debt or decide what to refactor
- Design a system (sequence diagrams, data flow, component boundaries)
- Evaluate a library/tool choice with tradeoffs

### Senior Frontend Engineer (`senior-frontend-engineer`)

Invoke when you need to:

- Build Next.js pages, layouts, or React components
- Implement UI from a design (with shadcn/ui, Tailwind, Radix)
- Handle client-side state, forms, or data fetching patterns
- Optimise Core Web Vitals, bundle size, or rendering strategy (ISR vs SSG vs CSR)
- Write frontend tests with Vitest + React Testing Library

### Senior Backend Engineer (`senior-backend-engineer`)

Invoke when you need to:

- Design or implement NestJS modules, services, or controllers
- Write GraphQL resolvers, schemas (code-first), or subscriptions
- Design database schemas (Prisma), write migrations, optimise queries
- Implement auth flows (NextAuth, JWT, Google OAuth)
- Build background jobs, queues, or event-driven patterns

### Senior DevOps Engineer (`senior-devops-engineer`)

Invoke when you need to:

- Write or modify Terraform configurations
- Set up or debug GitHub Actions workflows
- Configure Docker builds, ECR pushes, or container deployments
- Manage AWS resources (Lambda, App Runner, CloudFront, Aurora, S3)
- Set up monitoring, alerts, or logging (CloudWatch)
- Handle DNS, SSL/TLS (ACM, Route 53), or CDN configuration

### Fullstack MERN Engineer (`fullstack-mern-engineer`)

Invoke when you need to:

- Build a full-slice feature across MongoDB → Lambda → shared-types → Next.js
- Work in the Car Parts e-commerce monorepo (or similar MERN monorepo patterns)
- Design MongoDB schemas and Lambda handlers with Middy middleware
- Align frontend–backend contracts via shared-types packages
- Handle monorepo concerns: workspace scripts, cross-app refactoring, Nx integration

## Orchestrated Workflow

Features can be delivered through an orchestrated pipeline. See `docs/ORCHESTRATION-DESIGN.md` for the full design.

### The Orchestrator

The **Delivery Orchestrator** (`delivery-orchestrator`) automates the delivery pipeline. When given a feature brief (ideally with a Discovery Brief reference), it:

1. Reads the Discovery Brief (if provided) to anchor on client intent
2. Initialises state and creates the feature branch (on the target project)
3. Delegates exploration to the Solutions Architect
4. Delegates planning to the Tech Lead
5. Executes tasks wave-by-wave, delegating to specialist engineers
6. Delegates verification to the Tech Lead
7. Creates the PR and presents it for {{USER_NAME}}'s approval
8. Runs the retrospective via the Tech Lead and archives state on completion

**Architectural decisions during delivery** are routed to the Solutions Architect in **Delivery Advisory Mode** and recorded in `state.decisions[]` with `pillars` attribution. The Delivery Orchestrator does not make first-call architectural decisions — any generative change (multiple viable options, non-obvious tradeoffs) routes to SA regardless of pillar. Reactive changes (observation dictates the value) use the escape hatch, **except in the Security pillar** (no escape hatch, ever — Security always routes to SA + Legal-Compliance-Advisor). See `.claude/agents/delivery-orchestrator.md` § Architectural Routing Rules.

**Strategic decisions during delivery** (target user mismatch, MVP scope revision, vertical fit concerns) are escalated back to the **Studio Director**, who revises the Discovery Brief. The Delivery Orchestrator does not make strategic decisions.

**To start:** Invoke the Delivery Orchestrator with a feature brief and a Discovery Brief path. For new projects without a Discovery Brief, start with the Studio Director for Phase 1 Discovery first.
**To resume:** Use `/workflow:resume <slug>` or ask the Delivery Orchestrator to "resume <slug>".

The orchestrator is opt-in. All agents and skills work independently without it.

### Modes

- **Studio Mode** (full pipeline): `explore → plan → execute → verify` — for new features, complex changes
- **Sprint Mode** (fast track): `plan → execute → verify` — for bug fixes, well-understood patterns

### Workflow Skills (`.claude/commands/workflow/`)

| Skill            | Purpose                                         | Primary Agent         |
| ---------------- | ----------------------------------------------- | --------------------- |
| `explore`        | Socratic brainstorming → Design Document        | Solutions Architect   |
| `task-breakdown` | Design → micro-tasks with dependencies          | Tech Lead             |
| `execute-task`   | Single task execution in fresh context          | Assigned engineer     |
| `tdd`            | RED-GREEN-REFACTOR test-first protocol          | All engineers         |
| `verify-spec`    | Two-pass review: spec compliance + code quality | Tech Lead             |
| `retrospective`  | Post-delivery learning loop                     | Tech Lead             |
| `resume`         | Read state file, determine next action          | Delivery Orchestrator |

### Approval Gates

| Gate            | When                 | Who                     |
| --------------- | -------------------- | ----------------------- |
| Design approval | After explore phase  | {{USER_NAME}}           |
| Plan approval   | After task breakdown | {{USER_NAME}}           |
| PR approval     | After verification   | {{USER_NAME}} + Copilot |

Sprint Mode auto-approves design and plan gates — only the PR gate applies.

### State Tracking

- State file: `.artery/state-<slug>.json` per feature (ephemeral, not committed). Legacy single-feature mode uses `.artery/state.json`.
- Plans: `.artery/plans/<slug>.json` (committed)
- Feature docs: `docs/features/<slug>/DESIGN.md`, `PLAN.md`
- Config: `.artery/config.json`

State includes target project path, feature branch, task statuses, approval records, review results, fix loop count, and error log. The orchestrator reads/writes state after every meaningful action.

### Key Rules

- **Fresh context per task** — every agent invocation gets only the files it needs, not the whole codebase
- **Targeted `git add`** — never `git add -A` (catches untracked files from other agents)
- **One commit per task** — atomic, traceable commits with task ID in the body
- **Fail fast** — if a task can't complete, report and stop rather than producing broken output
- **Parallel wave execution** — when `useWorktrees` is enabled (default), tasks in the same wave run concurrently in sibling git worktrees with cherry-pick merge-back
- **Multi-feature support** — when `multiFeature` is enabled, each feature gets its own state file (`state-<slug>.json`); no two features may share the same project + branch
- **Fix loop limit** — verify → execute → verify cycles are capped (default: 2); recurring issues escalate to {{USER_NAME}}
- **Learning loop** — after each completed feature, the Tech Lead runs a retrospective (`/workflow:retrospective`) that produces: a structured post-mortem (`.artery/retrospectives/`), reusable pattern templates (`.artery/patterns/`), and actionable recommendations (`.artery/recommendations/`). The task-breakdown skill checks the pattern library before planning (Step 0), and pattern gotchas are surfaced to executing agents via task notes.

## SDLC

- **Trunk-based development** — short-lived feature branches off `main`, no long-lived branches
- **PR reviews** — every change gets reviewed; GitHub Copilot is configured as a reviewer
- **CI via GitHub Actions** — lint, type-check, test, build on every PR
- **Deploy on merge** — `main` is always deployable
