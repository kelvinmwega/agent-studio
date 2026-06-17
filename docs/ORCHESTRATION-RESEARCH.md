# Orchestration Research: Landscape Analysis & Implementation Strategy

> **Status:** ✅ Approved (2026-04-03) — validated via Phase 0 adoption on Fleet Log analytics page  
> **Author:** Kai (AI companion)  
> **Date:** 2026-04-03  
> **Approved:** 2026-04-03 by {{USER_NAME}}  
> **Purpose:** Deep research into existing orchestration frameworks, Claude Code's native capabilities, infrastructure automation patterns, and practical recommendations for {{STUDIO_NAME}}'s workflow engine.  
> **Validation:** Phase 0 tested successfully — Superpowers + Agent Teams + {{STUDIO_NAME}} agents proved effective on Fleet Log analytics page. Open questions resolved (see Section 10).
>
> **📜 Post-split note (2026-04-24):** This research predates the Studio Director / Delivery Orchestrator split. References to "Studio Director (Orchestration Mode)" should be read as the `delivery-orchestrator` agent. See `docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md` for the split rationale.

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Framework Landscape Analysis](#2-framework-landscape-analysis)
3. [Claude Code Native Capabilities (2026)](#3-claude-code-native-capabilities-2026)
4. [OpenClaw as Orchestration Runtime](#4-openclaw-as-orchestration-runtime)
5. [The Terraform Problem: Infrastructure Automation Strategy](#5-the-terraform-problem-infrastructure-automation-strategy)
6. [Build vs Adopt vs Compose](#6-build-vs-adopt-vs-compose)
7. [Recommended Architecture](#7-recommended-architecture)
8. [Infrastructure Blueprint Catalogue](#8-infrastructure-blueprint-catalogue)
9. [Implementation Roadmap (Revised)](#9-implementation-roadmap-revised)
10. [Open Questions](#10-open-questions)

---

## 1. Executive Summary

The orchestration design doc (ORCHESTRATION-DESIGN.md) defines a strong 4-phase workflow (Explore → Plan → Execute → Verify) with state management, quality gates, and context isolation. This research validates those decisions against the current framework landscape, identifies what to build vs. adopt, and solves the specific infrastructure deployment problem {{USER_NAME}} flagged as the real pain point.

**Key findings:**

1. **Don't build a standalone CLI.** GSD-2 went that route (Pi SDK, standalone binary) and gained power but also maintenance burden. {{STUDIO_NAME}} should compose existing tools (Claude Code Agent Teams + Superpowers skills + custom workflow skills) rather than build from scratch.

2. **Claude Code Agent Teams are the execution layer.** Anthropic's Agent Teams (Opus 4.6, Feb 2026) already handle parallel agent spawning, worktree isolation, shared task lists, and inter-agent communication. This is 60% of the orchestration engine — for free.

3. **Infrastructure is the bottleneck, not orchestration.** The Fleet Log experience proved that agent coordination works with manual orchestration. The real friction was Terraform: TLS errors, ECR tag conflicts, state management, SSL wiring. A catalogue of battle-tested Terraform blueprints solves more pain than a generic orchestrator.

4. **Superpowers gives you TDD and review discipline for free.** Install it as a plugin; don't reimplement its skills. Layer {{STUDIO_NAME}}'s custom workflow skills on top.

5. **Two modes matter: Studio Mode (full orchestration) and Sprint Mode (just execute).** Most tasks after the first project in a pattern are Sprint Mode — the design and planning phases are overkill for "another CRUD entity."

---

## 2. Framework Landscape Analysis

### 2.1 GSD-2 (Get Shit Done)

**What it is:** A standalone CLI built on the Pi SDK. Originally a prompt framework for Claude Code, v2 is a real agent runtime with its own execution engine, state machine, and web UI.

**Architecture:**

- Standalone CLI (`npm install -g gsd-pi@latest`)
- Discuss → Plan → Execute → Verify lifecycle (same as our design)
- Lean orchestrator using 15% of context budget, delegates to subagents
- SQLite-backed state engine with single-writer discipline
- Git worktree isolation per execution unit
- Auto-mode: walk away, come back to built project
- VS Code extension, web UI, mobile-responsive browser interface
- Supports Claude Code, OpenCode, and Gemini CLI as runtimes

**Strengths:**

- Most mature orchestration system in the space
- Hallucination guard: rejects execute-task agents that complete with zero tool calls
- Merge anchor verification: verifies code is on integration branch before deleting worktrees
- Quality gates: 8-question evaluation at planning and completion
- Managed RTK integration for shell output compression
- Offline mode with local models
- Cost and token tracking built in

**Weaknesses:**

- Standalone CLI = separate tool to maintain and learn
- Tied to Pi SDK ecosystem — not a natural fit for repos that live in Claude Code
- Overhead: installs its own binary, manages its own state in `.planning/`
- YOLO mode is impressive but risky for infrastructure work

**Relevance to {{STUDIO_NAME}}:**
GSD-2's lifecycle is exactly what we designed. The validation is that our 4-phase approach is battle-tested by the most popular framework in the space. However, we should **not install GSD-2** — we'd be adding a dependency that duplicates what Claude Code Agent Teams + our custom skills can do natively.

**What to steal:**

- Hallucination guard pattern (reject zero-tool-call completions)
- 8-question quality gates (adapt to our verify phase)
- Merge anchor verification before worktree cleanup
- Cost tracking per feature (add to retrospective)

### 2.2 Superpowers (Jesse Vincent / obra)

**What it is:** An agentic skills framework and software development methodology. 121K+ GitHub stars. Available as a Claude Code plugin, Cursor plugin, and manual install for Codex/OpenCode.

**Architecture:**

- Skills-based: markdown files that trigger automatically based on context
- 7 core skills: brainstorming, writing-plans, test-driven-development, subagent-driven-development, requesting-code-review, using-git-worktrees, finishing-a-development-branch
- Plugin-based distribution via Claude Code marketplace
- No standalone runtime — lives inside the coding agent

**Strengths:**

- Zero overhead: installs as a plugin, skills trigger automatically
- TDD enforcement is non-negotiable — deletes code written before tests
- Subagent-driven development with two-stage review (spec compliance + code quality)
- 85-95% test coverage when TDD enforcement is active
- Micro-task planning: 2-5 minute tasks (very granular)
- Token-efficient: minimal documentation in main context
- Works across Claude Code, Cursor, Codex, OpenCode, Gemini CLI, Copilot

**Weaknesses:**

- No state persistence between sessions (skills are stateless)
- No project-level orchestration (it's per-task, not per-feature)
- TDD deletion policy is too aggressive for infra work (you don't write tests for Terraform first)
- 2-5 minute micro-tasks may be too granular for our agents (15-30 min is more realistic)
- No learning loop or pattern extraction

**Relevance to {{STUDIO_NAME}}:**
Superpowers solves a different slice of the problem: **execution quality**. Its brainstorming, TDD, and review skills are exactly what our engineers should use _during_ task execution. But it doesn't solve orchestration (sequencing, state, dependencies, approval gates).

**Recommendation: Install Superpowers as a plugin in Claude Code.** Let it handle TDD, brainstorming, and review discipline. Layer our workflow skills (explore, task-breakdown, execute-task, verify-spec, resume) on top for orchestration.

**Coexistence plan:**

- Superpowers' `brainstorming` skill ≈ our Explore phase → let Superpowers handle it
- Superpowers' `writing-plans` skill ≈ our Plan phase → use ours (richer, with dependency graphs)
- Superpowers' `subagent-driven-development` ≈ our Execute phase → use ours (we have specialist agents, not generic subagents)
- Superpowers' `test-driven-development` + `requesting-code-review` → use as-is during execution
- Superpowers' `using-git-worktrees` → use as-is for parallel work

### 2.3 Taskmaster AI

**What it is:** A project management layer that breaks PRDs into structured, dependency-driven tasks for AI agents. Integrates with Cursor, Claude Code, Windsurf.

**Strengths:**

- Good at PRD → task breakdown (90% fewer errors reported)
- Clean dependency management
- Works across multiple AI environments

**Weaknesses:**

- Purely a task breakdown tool — no execution, no verification
- Quality depends entirely on PRD quality
- Doesn't understand codebase context (works from docs only)

**Relevance to {{STUDIO_NAME}}:**
Limited. Our Tech Lead agent already does task breakdown with codebase awareness. Taskmaster solves a problem we've already addressed better (our agents understand the code, not just the spec).

### 2.4 LangGraph / CrewAI / AutoGen

**What they are:** General-purpose agent orchestration frameworks.

**Why we're not using them:**

- They require writing Python/TypeScript orchestration code
- They're designed for building agent applications, not for orchestrating coding agents
- Claude Code already provides the agent runtime — adding LangGraph on top is abstraction over abstraction
- Maintenance burden of a custom orchestration codebase vs. configuration files (skills + prompts)

**What to learn from them:**

- LangGraph's checkpointing pattern (our state file serves the same purpose)
- CrewAI's role-based delegation (our agent roster already does this)
- The principle of "configuration over code" for orchestration rules

---

## 3. Claude Code Native Capabilities (2026)

Claude Code has evolved significantly. Understanding its current capabilities avoids building features that already exist.

### 3.1 Agent Teams (Opus 4.6 — Research Preview)

**Setup:**

```json
// settings.json
{ "env": { "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1" } }
```

**How it works:**

- Lead agent (your main Claude Code session) spawns teammate agents
- Each teammate operates in its own context window
- Teammates communicate via shared task list and peer-to-peer messaging
- `tmux` recommended for visibility (each agent gets its own pane)
- Requires Claude Code ≥ 2.1.32

**What this gives us for free:**

- ✅ Parallel agent execution
- ✅ Context isolation per agent
- ✅ Shared task list (inter-agent coordination)
- ✅ Direct agent-to-agent communication
- ✅ Lead agent synthesises results

**What we still need to build:**

- ❌ Phase-based workflow (Explore → Plan → Execute → Verify)
- ❌ Quality gates between phases
- ❌ Human approval checkpoints
- ❌ Persistent state across sessions
- ❌ Pattern library and learning loop
- ❌ Infrastructure blueprint selection

### 3.2 Claude Agent SDK

**What it is:** `@anthropic-ai/claude-agent-sdk` — programmatic access to agent capabilities.

**Key features:**

- `agents` parameter in `query()` for defining subagents
- `Agent` tool for invocation
- Context isolation: each subagent gets its own conversational context
- Only final message returned to parent

**Relevance:** If we ever want to build a CLI or API layer around the orchestrator, this is the SDK. For now, Agent Teams + skills are sufficient.

### 3.3 Existing Claude Code Capabilities We Should Use

| Feature                 | What It Does                    | Our Use                                          |
| ----------------------- | ------------------------------- | ------------------------------------------------ |
| `.claude/agents/*.md`   | Role-specific agent definitions | Already in use — 11 agents                       |
| `.claude/commands/*.md` | Slash command skills            | Already have 8, adding 6 workflow skills         |
| `.claude/hooks/*.md`    | Lifecycle hooks                 | 7 hooks active (format, type-check, guard, test) |
| `.claude/rules/*.md`    | Auto-loaded per-file-type rules | 6 rules active                                   |
| `--agent` flag          | Invoke specific agent           | Use in workflow skills                           |
| `--print` mode          | Non-interactive output          | Use for automated execution                      |
| Git worktrees           | Parallel isolation              | Use for wave execution                           |
| Plugin marketplace      | Install third-party skills      | Install Superpowers                              |

---

## 4. OpenClaw as Orchestration Runtime

OpenClaw provides an alternative execution path for when orchestration needs to happen outside Claude Code sessions (e.g., scheduled runs, remote triggers, cross-project coordination).

### 4.1 ClawFlow

ClawFlow is OpenClaw's workflow primitive for multi-step background work:

- Flow identity and ownership
- Waiting state management
- Small persisted outputs between steps
- Finish/fail/cancel/blocked states

**Pattern:**

```
createFlow → runTaskInFlow → setFlowWaiting → resumeFlow → finishFlow
```

**Where it fits:** ClawFlow could manage the overall feature lifecycle (Explore → Plan → Execute → Verify) with each phase as a flow step, spawning ACP sessions for Claude Code agent work.

### 4.2 OpenClaw ↔ Claude Code Integration

| OpenClaw Capability              | How It Maps to Our Workflow                              |
| -------------------------------- | -------------------------------------------------------- |
| `sessions_spawn(runtime: "acp")` | Spawn Claude Code agent for a specific task              |
| `sessions_spawn(mode: "run")`    | One-shot isolated execution (perfect for task execution) |
| Cron jobs                        | Scheduled tech debt runs, nightly feature delivery       |
| `HEARTBEAT.md`                   | Progress check-ins during long-running features          |

### 4.3 Dual-Runtime Strategy

- **Interactive mode:** {{USER_NAME}} working in Claude Code, Studio Director orchestrates using Agent Teams + workflow skills
- **Background mode:** OpenClaw ClawFlow orchestrates via ACP, spawning Claude Code sessions for each phase/task
- **Same workflow skills, same state file, same quality gates** — the runtime changes, the process doesn't

---

## 5. The Terraform Problem: Infrastructure Automation Strategy

> _"The real pain being getting the terraform infra deployed to AWS"_ — {{USER_NAME}}

This is the core insight. The orchestration design handles agent coordination well. But **infrastructure deployment is where projects actually get stuck.** Let's solve this directly.

### 5.1 What Went Wrong (Fleet Log Retrospective)

| Issue                         | Root Cause                                                                                                        | Time Wasted   | Pattern                                                         |
| ----------------------------- | ----------------------------------------------------------------------------------------------------------------- | ------------- | --------------------------------------------------------------- |
| P1011 TLS error               | Prisma 7 driver adapter uses raw `pg` driver which is strict about TLS; RDS uses Amazon CA not trusted by Node.js | ~2 hours      | **SSL/TLS mismatch between app framework and managed database** |
| ECR immutable tags + "latest" | Immutable tag policy + pushing "latest" = fail on second deploy                                                   | ~1 hour       | **Container registry configuration**                            |
| `.platform/` not in ZIP       | EB deployment ZIP missing platform hooks                                                                          | ~30 min       | **EB deployment packaging**                                     |
| ACM cert cross-account wiring | NewsPulse cert in shared-infrastructure, aliases in newspulse CloudFront                                          | Research time | **Multi-repo infrastructure dependency**                        |

### 5.2 The Blueprint Catalogue Approach

Instead of making the DevOps agent figure out infrastructure from scratch each time, create **pre-validated Terraform blueprints** — complete module sets for common deployment patterns that have already been through the pain.

Each blueprint includes:

1. **Terraform modules** — production-ready, with sensible defaults
2. **Known gotchas** — a `GOTCHAS.md` documenting every issue we've hit
3. **Variable templates** — `terraform.tfvars.example` with all required values
4. **CI/CD template** — GitHub Actions workflow for the specific deployment pattern
5. **Application requirements** — what the app needs to do (SSL handling, health check endpoint, env vars)
6. **Cost estimate** — rough monthly cost at minimum viable scale

### 5.3 Proposed Blueprint Catalogue

Based on {{STUDIO_NAME}}'s existing projects and likely future work:

#### Blueprint 1: Static Site + CloudFront (NewsPulse pattern)

```
Modules: S3, CloudFront, ACM, Route 53
CI/CD: Build → S3 sync → CloudFront invalidate
Cost: ~$1-5/month
Use when: SSG sites, SPAs, static exports
Gotchas: ACM must be in us-east-1 for CloudFront, OAC not OAI
```

#### Blueprint 2: Elastic Beanstalk + RDS (Fleet Log pattern)

```
Modules: VPC, EB (single-container Docker), RDS PostgreSQL, ECR, Route 53, ACM
CI/CD: Build → ECR push (sha-* tags only) → EB deploy → health check
Cost: ~$30-50/month (t3.micro EB + db.t3.micro RDS)
Use when: Full-stack web apps with relational DB
Gotchas:
  - ECR: immutable tags + unique sha-* only (no "latest")
  - RDS SSL: pass sslmode=require + sslrootcert in DATABASE_URL for Prisma 7
  - EB: .platform/ must be in deploy ZIP
  - EB: docker-entrypoint.sh for migrations
  - Health check: /api/health must return 200 within 5s
```

#### Blueprint 3: App Runner + Aurora Serverless v2 (F1 Companion pattern)

```
Modules: VPC, App Runner, Aurora Serverless v2, ECR, CloudFront + S3 (frontend), Route 53, ACM
CI/CD: Frontend → S3/CloudFront; API → ECR/App Runner
Cost: ~$15-40/month (App Runner scales to zero, Aurora min 0.5 ACU)
Use when: API-heavy apps, GraphQL, serverless backend
Gotchas:
  - App Runner VPC connector needed for Aurora access
  - Aurora: min capacity 0.5 ACU (can't go lower)
  - App Runner auto-deploy from ECR requires service role
```

#### Blueprint 4: Lambda + API Gateway + DynamoDB/RDS (e-commerce pattern)

```
Modules: API Gateway, Lambda (with layers), DynamoDB or RDS, S3, CloudFront, Route 53, ACM
CI/CD: Build → Lambda deploy → API Gateway stage
Cost: ~$5-20/month (pay-per-request)
Use when: Event-driven, API-first, serverless monorepo
Gotchas:
  - Lambda layers for node_modules (lockfile must be included)
  - Cold starts: provision concurrency or use SnapStart
  - API Gateway: custom domain requires ACM in same region
```

#### Blueprint 5: Vercel + Managed Services (fast mode)

```
Modules: Vercel project (Terraform provider exists), external DB (Neon/Supabase/PlanetScale)
CI/CD: git push → Vercel handles everything
Cost: ~$0-20/month (Vercel free tier + managed DB free tier)
Use when: Speed matters more than cloud learning, prototypes, demos
Gotchas:
  - Less learning value for AWS DevOps cert prep
  - Vendor lock-in on edge functions
  - Limited to what Vercel supports
```

### 5.4 Blueprint Selection in the Workflow

During the **Explore phase**, the Solutions Architect should:

1. Read the feature brief
2. Check `.artery/blueprints/` for matching patterns
3. Recommend a blueprint (or flag that a custom approach is needed)
4. Document the choice and rationale in the Design Document

During the **Execute phase**, the DevOps agent should:

1. Copy the blueprint modules to the project's `infrastructure/` directory
2. Fill in `terraform.tfvars` from the project's requirements
3. Run `terraform plan` and review the output
4. Apply with human approval gate (always — infra changes are never autonomous)

### 5.5 Terraform Safety Rules (Non-Negotiable)

These rules should be in every DevOps agent prompt and enforced by hooks:

1. **Never `terraform apply` without human approval** — even in autonomous mode
2. **Always `terraform plan` first** — the plan output goes into the PR description
3. **State must be remote** (S3 + DynamoDB lock) — never local state in CI
4. **Secrets in AWS SSM/Secrets Manager** — never in tfvars, never in state
5. **Immutable tags only** for container images — no "latest"
6. **Blast radius check:** if `terraform plan` shows >10 resources changing, pause and flag
7. **Cost estimate:** run `infracost` or equivalent before applying
8. **Separate state per environment** — dev, staging, prod never share state files

---

## 6. Build vs Adopt vs Compose

Based on the research, here's the decision matrix:

| Capability                       | Build                              | Adopt                                | Compose | Decision                                                              |
| -------------------------------- | ---------------------------------- | ------------------------------------ | ------- | --------------------------------------------------------------------- |
| TDD enforcement                  | ❌                                 | Superpowers plugin                   | ✅      | **Adopt** — install Superpowers                                       |
| Brainstorming / design phase     | ❌                                 | Superpowers `brainstorming` skill    | ✅      | **Adopt** — but enhance with our Solutions Architect context          |
| Task breakdown with dependencies | ✅ Custom skill                    | Taskmaster AI                        | ❌      | **Build** — our Tech Lead agent has codebase context Taskmaster lacks |
| Parallel agent execution         | ❌                                 | Claude Code Agent Teams              | ✅      | **Adopt** — already built, just enable                                |
| Git worktree isolation           | ❌                                 | Claude Code native / Superpowers     | ✅      | **Adopt**                                                             |
| State persistence                | ✅ `.artery/state.json`            | ❌ No framework does this for us     | ❌      | **Build** — files on disk, simple JSON                                |
| Quality gates                    | ✅ Custom workflow skills          | Partially from GSD-2 patterns        | ✅      | **Build** — steal GSD-2's 8-question pattern, adapt to our gates      |
| Human approval checkpoints       | ✅ State machine + workflow skills | ❌                                   | ❌      | **Build** — specific to our approval flow                             |
| Pattern library / learning       | ✅ `.artery/patterns/`             | ❌                                   | ❌      | **Build** — this is our IP                                            |
| Infrastructure blueprints        | ✅ `.artery/blueprints/`           | ❌                                   | ❌      | **Build** — from our own battle scars                                 |
| Background orchestration         | ❌                                 | OpenClaw ClawFlow                    | ✅      | **Adopt** — use ClawFlow for non-interactive flows                    |
| Hallucination guard              | ✅ Skill check                     | GSD-2 pattern                        | ✅      | **Build** — add to execute-task skill                                 |
| Code review                      | ❌                                 | Superpowers `requesting-code-review` | ✅      | **Adopt** — extend with our spec compliance pass                      |
| Cost tracking                    | ✅ Retrospective skill             | ❌                                   | ❌      | **Build** — per-feature cost in retrospective                         |

**Summary: Build 7 things. Adopt 5 things. Compose everything together.**

The 7 things to build are all **markdown files** (workflow skills + JSON schemas). No CLI. No runtime. No dependencies. Just skills that tell agents what to do, and a state file that tracks where we are.

---

## 7. Recommended Architecture

### 7.1 Layered Composition

```
┌─────────────────────────────────────────────────┐
│           {{USER_NAME}} (CEO / Strategic Decisions)      │
├─────────────────────────────────────────────────┤
│        Studio Director (Orchestration Mode)       │
│   ┌─────────────────────────────────────────┐   │
│   │     {{STUDIO_NAME}} Workflow Skills          │   │
│   │  (explore, task-breakdown, execute,     │   │
│   │   verify, resume, retrospective)        │   │
│   └───────────────┬─────────────────────────┘   │
│                   │                              │
│   ┌───────────────┴─────────────────────────┐   │
│   │       Superpowers Plugin                 │   │
│   │  (TDD, brainstorming, code review,      │   │
│   │   git worktrees, subagent dev)           │   │
│   └───────────────┬─────────────────────────┘   │
│                   │                              │
│   ┌───────────────┴─────────────────────────┐   │
│   │     Claude Code Agent Teams              │   │
│   │  (parallel execution, context isolation, │   │
│   │   shared task list, inter-agent comms)   │   │
│   └───────────────┬─────────────────────────┘   │
│                   │                              │
│   ┌───────────────┴─────────────────────────┐   │
│   │    11 {{STUDIO_NAME}} Specialist Agents       │   │
│   │  (Studio Director, Solutions Architect,  │   │
│   │   Tech Lead, Frontend, Backend, DevOps,  │   │
│   │   Fullstack, PM, Finance, Legal, Growth) │   │
│   └─────────────────────────────────────────┘   │
├─────────────────────────────────────────────────┤
│  State: .artery/state.json                       │
│  Blueprints: .artery/blueprints/                 │
│  Patterns: .artery/patterns/                     │
│  Config: .artery/config.json                     │
├─────────────────────────────────────────────────┤
│  Alternative Runtime: OpenClaw ClawFlow           │
│  (background/scheduled orchestration via ACP)     │
└─────────────────────────────────────────────────┘
```

### 7.2 Two Operating Modes

**Studio Mode (full pipeline):**

- For new projects, new verticals, unfamiliar patterns
- All 4 phases: Explore → Plan → Execute → Verify
- Human approval at design, plan, and PR stages
- Full retrospective on completion

**Sprint Mode (fast execution):**

- For known patterns (e.g., "add another CRUD entity")
- Skip Explore and Plan — go straight to Execute
- Pattern library provides the task template
- Autonomous execution with verification
- Human approval at PR only

The Studio Director decides which mode based on:

1. Does a matching pattern exist in `.artery/patterns/`?
2. Has {{USER_NAME}} marked this as "autonomous-safe"?
3. Is this a new domain or technology?
4. Does it involve infrastructure changes? (always Studio Mode)

---

## 8. Infrastructure Blueprint Catalogue

### 8.1 Directory Structure

```
.artery/
  blueprints/
    static-cloudfront/
      modules/           # Terraform modules
      ci-cd/             # GitHub Actions templates
      BLUEPRINT.md       # Description, use cases, cost estimate
      GOTCHAS.md         # Battle-tested pain points
      terraform.tfvars.example
    elastic-beanstalk-rds/
      modules/
      ci-cd/
      BLUEPRINT.md
      GOTCHAS.md
      terraform.tfvars.example
    app-runner-aurora/
      ...
    lambda-api-gateway/
      ...
    vercel-managed/
      ...
```

### 8.2 Blueprint Metadata (BLUEPRINT.md)

```markdown
# Blueprint: Elastic Beanstalk + RDS

## When to Use

- Full-stack web app with PostgreSQL
- Need for SSH access to instances
- Learning Elastic Beanstalk (AWS DevOps cert prep)

## When NOT to Use

- Serverless-first architecture (use Lambda or App Runner)
- Simple static site (use CloudFront + S3)
- Need auto-scaling to zero (EB always has at least 1 instance)

## Stack

- VPC (2 public + 2 private subnets)
- Elastic Beanstalk (single-container Docker, t3.micro)
- RDS PostgreSQL 16 (db.t3.micro, multi-AZ optional)
- ECR (for Docker images)
- Route 53 + ACM (custom domain + SSL)

## Cost Estimate

| Resource          | Monthly Cost |
| ----------------- | ------------ |
| EB (t3.micro)     | ~$8          |
| RDS (db.t3.micro) | ~$15         |
| ECR               | ~$1          |
| Route 53          | ~$0.50       |
| Data transfer     | ~$1-5        |
| **Total**         | **~$25-30**  |

## Prerequisites

- AWS account with appropriate IAM permissions
- Route 53 hosted zone for the domain
- GitHub repo with Dockerfile

## Variables Required

- `project_name` — used for resource naming
- `environment` — dev/staging/prod
- `domain_name` — e.g., fleet.{{STUDIO_HANDLE}}.com
- `db_instance_class` — e.g., db.t3.micro
- `node_version` — for Dockerfile base image
```

### 8.3 Populating from Existing Projects

The initial blueprint catalogue should be extracted from {{STUDIO_NAME}}'s existing infrastructure:

| Blueprint             | Source Project                        | Status               |
| --------------------- | ------------------------------------- | -------------------- |
| static-cloudfront     | NewsPulse + shared-infrastructure     | Extract & generalise |
| elastic-beanstalk-rds | Fleet Log                             | Extract & generalise |
| app-runner-aurora     | F1 Companion (designed, not deployed) | Build when deployed  |
| lambda-api-gateway    | e-commerce                            | Extract & generalise |
| vercel-managed        | New (reference blueprint)             | Write from scratch   |

---

## 9. Implementation Roadmap (Revised)

The original design proposed 4 weekly phases. This revised roadmap accounts for what we can adopt vs. build, and prioritises the infrastructure pain point.

### Phase 0: Adopt & Configure (Day 1-2)

**Zero code. Just configuration.**

1. Enable Claude Code Agent Teams:
   ```json
   // settings.json
   { "env": { "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1" } }
   ```
2. Install `tmux` (if not already — for Agent Teams visibility)
3. Install Superpowers plugin in Claude Code:
   ```
   /plugin marketplace add obra/superpowers-marketplace
   /plugin install superpowers@superpowers-marketplace
   ```
4. Verify: start a new Claude Code session, ask "Do you have superpowers?" and test Agent Teams with a simple task
5. Document any conflicts between Superpowers skills and our existing skills/hooks

**Value:** Immediately get TDD enforcement, structured brainstorming, parallel execution, and code review discipline.

### Phase 1: Infrastructure Blueprints (Week 1)

**The highest-value deliverable. Solves the real pain.**

1. Extract Terraform modules from Fleet Log into `elastic-beanstalk-rds` blueprint
2. Extract modules from NewsPulse into `static-cloudfront` blueprint
3. Extract modules from e-commerce into `lambda-api-gateway` blueprint
4. Write `GOTCHAS.md` for each blueprint (from memory — Fleet Log TLS, ECR tags, etc.)
5. Write `BLUEPRINT.md` with selection criteria and cost estimates
6. Create CI/CD templates for each blueprint
7. Add blueprint selection guidance to the Solutions Architect agent prompt

**Value:** Next project, the DevOps agent picks a blueprint, fills in vars, and avoids all the pain Fleet Log went through.

### Phase 2: Workflow Skills (Week 2)

**The orchestration layer — 6 markdown files.**

1. `workflow/explore.md` — Socratic exploration protocol (complements Superpowers brainstorming)
2. `workflow/task-breakdown.md` — Tech Lead task decomposition with dependency graph
3. `workflow/execute-task.md` — Task execution envelope with context isolation
4. `workflow/verify-spec.md` — Acceptance criteria checklist (steal GSD-2's 8-question pattern)
5. `workflow/resume.md` — Read state file, determine next action
6. `workflow/retrospective.md` — Post-delivery learning extraction

**Plus:**

- `.artery/config.json` — orchestration settings
- State file schema (`.artery/state.json`)
- Update Studio Director prompt with orchestration mode
- Update CLAUDE.md with orchestration section

**Value:** Standardised workflow. {{USER_NAME}} says "build X" and the system walks through all phases.

### Phase 3: State Machine + Sprint Mode (Week 3)

1. Implement state file read/write in the `resume` skill
2. Add phase transition logic with quality gate checks
3. Build Sprint Mode — pattern matching + fast-path execution
4. Create initial pattern templates from Fleet Log:
   - `prisma-crud.json` — the CRUD pattern that repeated 3 times
   - `nextjs-ssr-app.json` — the overall Fleet Log scaffold pattern
5. Test on a real feature (e.g., adding a new entity to Fleet Log, or a new {{STUDIO_NAME}} project)

**Value:** The system remembers what works and gets faster over time.

### Phase 4: Learning Loop + Polish (Week 4)

1. Implement retrospective skill (triggered on feature completion)
2. Wire pattern lookup into task-breakdown skill
3. Add cost tracking to retrospectives
4. Write documentation for the full system
5. First real retrospective on a completed feature

**Value:** Continuous improvement. The system learns from every delivery.

---

## 10. Open Questions — Resolved

All open questions resolved by {{USER_NAME}} on 2026-04-03 after Phase 0 validation on Fleet Log analytics page.

### 10.1 Superpowers Coexistence — ✅ Option A (Confirmed)

**Decision:** Option A. Superpowers handles brainstorming and TDD enforcement; our Explore skill handles strategic fit, design doc output, and {{STUDIO_NAME}}-specific framing.

**Validation:** Phase 0 testing confirmed Superpowers works well alongside the {{STUDIO_NAME}} agents, especially with sub-agent delegation via Agent Teams. No conflicts observed.

### 10.2 Agent Teams Token Cost — ✅ Actioned (context & token efficiency pass)

**Decision:** Addressed by a dedicated context-engineering pass — see `docs/CONTEXT-ENGINEERING.md`, grounded in Anthropic's current guidance (context as a finite resource; smallest set of high-signal tokens; tool minimalism; sub-agent context isolation).

**Done:**

- **Tiered model selection is in place** — implementation agents (frontend, backend, devops, fullstack) run on Sonnet; advisory and orchestration agents (Studio Director, Solutions Architect, Product Manager, Tech Lead, Delivery Orchestrator) run on Opus.
- **Per-agent tool minimalism** — each agent's `mcpServers` list is trimmed to the minimal viable set for its role, so unused tool schemas no longer load into context (e.g. frontend no longer loads Terraform/AWS provisioning tools; advisory agents no longer load browser/UI tooling).
- **Orchestrator prompt slimmed ~31%** — detailed phase procedure now delegates to the workflow skills (just-in-time) rather than re-narrating them.
- **Inherited conventions de-duplicated** — agents no longer restate `CLAUDE.md` / `.claude/rules/*`.
- **Sub-agent context isolation** — delegated agents return condensed summaries (≤ ~2K tokens), not raw working context.

**Still open:**

- Set concurrency limits in `.artery/config.json` to cap parallel burn.
- Track per-feature token cost in retrospectives to find further savings.

### 10.3 Terraform Plan Approval in CI — ✅ Option C (primary) + Option B (dev/break-glass)

**Decision:**

- **Production:** Option C — GitHub Actions with environment protection rules (manual approval step)
- **Dev/Staging:** Option B — {{USER_NAME}} runs `terraform apply` locally for faster iteration
- **Break-glass:** Option B available for all environments when CI is blocked or time-critical

### 10.4 Cross-Project Orchestration — ✅ Short-term manual, long-term design

**Decision:**

- **Short term:** Document dependencies in `BLUEPRINT.md`, handle cross-repo wiring manually
- **Long term:** Design cross-repo dependency graph when domain count increases enough to warrant it
- This is a known trade-off: simplicity now, complexity later when the pain is real

### 10.5 When to Use Vercel vs AWS — ✅ AWS Priority

**Decision:** AWS takes priority. Cloud skills and infrastructure automation are a strategic investment for:

- AWS DevOps Professional certification
- {{STUDIO_NAME}}'s competitive positioning ("we own the infrastructure")
- Deep understanding of cloud services that Vercel abstracts away

Vercel remains available for specific cases but is not the default path.

---

_This research document should be read alongside ORCHESTRATION-DESIGN.md. Together they form the complete picture: the design doc defines the system; this doc validates, refines, and extends it based on the current landscape._
