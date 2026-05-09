# Design: Splitting the Studio Director — Strategy vs Orchestration

**Feature:** sd-orchestrator-split
**Author:** Kai, in collaboration with {{USER_NAME}}
**Date:** 2026-04-24
**Status:** Design — ready for review
**Related:** `docs/reviews/SD-SA-BOUNDARY-DESIGN.md` (sibling problem — architecture leak), `docs/INTAKE-PROCESS.md` (Phases 1–5)

---

## 1. Problem statement

The Studio Director (SD) is structurally doing two very different jobs:

- **Strategic / Intake work** — project evaluation, discovery conversations with the client, shaped briefs, vertical strategy, portfolio positioning, go/no-go, prioritisation (Intake Phase 1 per `INTAKE-PROCESS.md`; also re-engaged if delivery escalates a strategic concern).
- **Delivery orchestration** — state-machine driven feature delivery for Intake Phases 4–5: mode selection (studio/sprint), feature branch creation, explore → plan → execute → verify, worktree management, fix-loop, SA delegation, retrospectives.

These are loaded into the **same agent prompt** (`studio-director.md`, currently **1,189 lines**). As a result:

1. **Context pollution.** When {{USER_NAME}} spends three days onboarding the foodie-social project (strategic mode), the entire 900-line orchestration runtime — state machine, worktree logic, wave execution, cherry-pick merge-back, fix-loop protocol, delegation envelopes — is loaded into every turn of a strategic conversation. None of it is exercised. It consumes tokens, dilutes focus, and confuses the model about *which* job it is doing right now.
2. **Symmetrical pollution on the delivery side.** When SD is orchestrating a feature, the ~250 lines of studio-level persona (verticals, business models, brand pillars, portfolio pitch) are loaded but not used. Sprint Mode loads explore-phase scaffolding it never runs.
3. **The disambiguation rule doesn't scale.** SD's current rule — "If the request could be either strategic advice or a delivery brief, ask: 'Do you want me to advise on this or orchestrate delivery?'" — papers over the split. The right answer is a structural separation where the question doesn't arise: a different agent is in the seat.
4. **Hard to evolve each mode independently.** A change to the orchestration state machine (Phase B/C/D work) forces a re-read of the strategy persona, and vice versa. The two concerns are on different change cadences but share one file.
5. **Hand-off from Intake to Orchestration is implicit.** Today there is no named asset that crosses the boundary. The intake conversation lives in {{USER_NAME}}'s session history; the orchestrator is supposed to "enter orchestration mode when you receive a feature brief" — but the brief is ad-hoc, and the discovery context that produced it is lost. The orchestrator re-reads DESIGN.md / PRD later but has no compact, canonical **"client intent"** artefact at the moment of handover.

The evidence: {{USER_NAME}} has spent the last three days working with SD on intake for foodie-social (see `docs/intake/foodie-social/`). He observed that the orchestration context was dead weight throughout. If/when he hands foodie-social off to execution, the strategic context that shaped the brief will not travel with it in any structured form.

This is a **sibling problem** to the SD–SA boundary design (`SD-SA-BOUNDARY-DESIGN.md`). That design addressed architecture leaking into the orchestrator during in-flight delivery. This design addresses strategy leaking into the orchestrator across the entire lifecycle. Same failure mode — an overloaded Studio Director — but a different leak surface.

## 2. Why it happens (structural causes)

1. **The agent was designed in one pass.** SD was the first agent built in the studio layer; orchestration mode was added later by extending the same file rather than splitting. There was never a deliberate decision to merge strategy and orchestration — it happened through successive `feat:` PRs.
2. **Claude Code agents are prompt-bounded.** A sub-agent in Claude Code = one markdown file + MCP config. There's no mechanism to lazy-load one "half" of an agent based on invocation. Either the whole file is in context or none of it is.
3. **No explicit handoff artefact exists between Intake and Orchestration.** `INTAKE-PROCESS.md` describes Phase 3 output as "PRD + Solution Design + Project Brief" but there is no single canonical file that tells the orchestrator *this is what the client wants and why*. The orchestrator therefore cannot start from a compact client-intent document — it has to either be told via chat (which loses context across sessions) or re-derive intent by reading multiple large documents.
4. **Mode-based branching inside one prompt is fragile.** The current `studio-director.md` has an "Orchestration Mode" section with a disambiguation rule at the top. The model is expected to notice the trigger, self-route, and then confine its reasoning to that half of its own prompt. This works *most* of the time but degrades as the prompt grows. It is a layered-responsibility anti-pattern at the agent level.

## 3. Goals

- **Split the Studio Director into two agents** along the natural seam: strategic / intake work vs delivery orchestration.
- **Define a single, named handoff asset** — the **Discovery Brief** — that captures client intent, travels from Intake to Orchestration, and becomes the orchestrator's canonical input for Phase 4+ work.
- **Preserve the Intake Phases 1–5 pipeline** as the authoritative process model; re-map it onto the split so each phase has one clear owner.
- **Reduce the orchestrator's prompt footprint** by ~60% (drop the strategic persona) while keeping its full operational capability.
- **Reduce the strategist's prompt footprint** to the strategic persona + intake playbook (drop the 900-line state machine).
- **Preserve shared context minimally.** Both agents know {{STUDIO_NAME}}'s portfolio and verticals at a reference level, but only the strategist carries the deep framework library.
- **No regression on the SD–SA boundary work.** Rule 12, Architectural Routing Rules, the `decisions[]` state field, Delivery Advisory Mode — all survive and apply to the new Orchestrator.

## 4. Non-goals

- This is **not** a re-design of Intake Phases 1–5. The phases stay; we only clarify which agent owns which.
- This is **not** a change to the Solutions Architect, Tech Lead, Product Manager, or any engineering agent.
- This does **not** propose a third-party workflow engine, a runtime harness, or a replacement for Claude Code sub-agents. Split = two files, same mechanism.
- This does **not** retire the "Studio Director" persona as a human-facing concept. {{USER_NAME}} still has a Studio Director. It is now a smaller, sharper role focused on strategy — not delivery plumbing.
- This does **not** change the existing orchestration semantics (studio/sprint modes, approval gates, state schema, worktree layout). Those are *re-homed*, not rewritten.

## 5. Design decisions

Numbered for auditability.

### D1. Split into two agents: `studio-director` and `delivery-orchestrator`

Two Claude Code sub-agents, two markdown files, two distinct MCP configurations.

| Agent | Owns | Prompt size (target) | Change cadence |
| --- | --- | --- | --- |
| `studio-director` (strategic) | Intake Phases 1 & (approval for) 4–5; portfolio positioning; vertical strategy; go/no-go; prioritisation; partnerships; strategic advisory conversations; producing the **Discovery Brief** as the handoff asset | ~300–400 lines | Slow (quarterly-ish — updates when the portfolio or strategy shifts) |
| `delivery-orchestrator` (new agent) | Intake Phases 4–5 execution; feature-brief routing; mode selection (studio/sprint); the full explore → plan → execute → verify → complete state machine; worktree management; SA delegation (Delivery Advisory); fix-loop; retrospectives | ~800 lines | Faster (per-Phase engine work — Phases B/C/D/E) |

**Naming rationale.**

- `studio-director` keeps the existing name because the strategic role *is* the original Studio Director ({{USER_NAME}}'s founder-operator voice). The code in `.claude/agents/studio-director.md` shrinks to cover only this role.
- `delivery-orchestrator` is the new file name. It is a better fit for the role — it orchestrates delivery. It is not a "director". Calling it `orchestrator` reflects the machinery-of-delivery job. A future rename to `engine-conductor` or similar is possible but out of scope for this PR.

### D2. Introduce the **Discovery Brief** as the canonical client-intent asset

A Discovery Brief is a short, named document that:

- Is produced by the Studio Director at the end of Intake Phase 1 (Discovery)
- Captures **client intent** — what the client wants, who for, why now, what success looks like, what appetite is available, and the studio's strategic assessment
- Lives at `docs/intake/<project-slug>/DISCOVERY-BRIEF.md` in the target project (or in an intake workspace until the project exists)
- Is the **single canonical input** the Delivery Orchestrator reads when it starts Intake Phase 4 (Scaffold) — not the Solution Design (that is SA's territory), not the PRD (that is PM's territory), not chat history.

The Delivery Orchestrator's first action on invocation is: *read the Discovery Brief at the provided path*. Everything else (Solution Design, PRD, DESIGN.md) is referenced from within the Discovery Brief so the orchestrator can pull them in on demand.

**Format:** the canonical template is maintained at [`docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`](../intake/DISCOVERY-BRIEF-TEMPLATE.md) — that file is the single source of truth. To avoid drift, the full section-by-section shape is **not** duplicated here. At a glance, it is 10 numbered sections:

1. Opportunity
2. Target user
3. Core value proposition
4. MVP scope (3–5 items)
5. Explicitly out of scope for MVP
6. Success metrics
7. Constraints
8. Strategic fit ({{STUDIO_NAME}})
9. Referenced assets
10. Handoff notes for the Delivery Orchestrator

Front-matter fields: `Slug`, `Author`, `Date`, `Status` (`Draft` | `Approved` | `Superseded`), `Intake source`.

If any future edit changes headings or field names, the template file wins and this list must be re-derived from it.

**Why this asset, not a bigger one:**

- Solution Design is large (15 sections) and technical — it belongs to SA.
- PRD is feature-breakdown — it belongs to PM.
- The Discovery Brief is the **only** artefact that captures *why are we doing this and for whom* in a form short enough to sit in the orchestrator's context every time. It is the compressed version of Intake Phase 1's thinking, retained as the reference for all downstream work.
- A concrete, existing example is the foodie-social Shaped Brief at `docs/intake/foodie-social/SHAPED-BRIEF.md`. That document already closely matches this shape — the Discovery Brief is effectively a renamed, slightly expanded version of the Shaped Brief, promoted from an informal artefact to the canonical handoff asset.

### D3. The handoff protocol

When strategy work is complete and {{USER_NAME}} wants to move a project into delivery:

1. Studio Director confirms the Discovery Brief is written, committed to the project repo (or intake workspace), and approved.
2. Studio Director says: *"Discovery Brief is ready at `<path>`. Ready to hand off to the Delivery Orchestrator."*
3. {{USER_NAME}} invokes the Delivery Orchestrator with: *"Start Phase 4 scaffold for `<project-slug>`. Discovery Brief: `<path>`."* (or: *"Start Phase 5 feature delivery for `<feature>` on `<project>`. Discovery Brief: `<path>`. PRD story: `<story-id>`."*)
4. The Delivery Orchestrator reads the Discovery Brief first, then proceeds into its normal pipeline (mode selection, branch creation, state file init, etc.).
5. The Delivery Orchestrator's state file (`.artery/state-<slug>.json`) gains a new field: `"discoveryBrief": "<path>"`. This is how it retains the pointer back to the strategic context if it needs to re-read it during a long-running orchestration.

The inverse path exists too: if during delivery a feature reveals that the strategic assumption is wrong (e.g., the target user was wrong, the vertical alignment was optimistic), the orchestrator **escalates to the Studio Director** and the Discovery Brief is revised. This is a strategic intervention, not an orchestrator decision.

### D4. Re-mapping Intake Phases 1–5 onto the split

Authoritative ownership after the split:

| Phase | Today | After split | Notes |
| --- | --- | --- | --- |
| 1. Discovery | SD (strategic) | Studio Director | Same work, smaller prompt around it |
| 2. Solution Design | SA | SA | Unchanged |
| 3. Product Breakdown | PM | PM | Unchanged |
| 4. Scaffold | SD (orchestration) | **Delivery Orchestrator** | Sprint mode by default |
| 5. Feature Delivery | SD (orchestration) | **Delivery Orchestrator** | Studio or Sprint mode per feature |

The Studio Director **approves** at strategic moments (accept/reshape/decline at Phase 1 close; strategic pivots if the project diverges from the Discovery Brief) but does not run Phases 4 or 5.

### D5. Shared context (minimal, deliberate)

Both agents need to know {{STUDIO_NAME}} exists and what it does. To avoid duplication drift:

- A new small file `docs/STUDIO-CONTEXT.md` (or similar) holds the one-paragraph studio description, the portfolio name list, and the priority verticals — **as a reference**, not a prompt include.
- Each agent's prompt includes a short "Studio context" section pointing to this file and giving the absolute minimum (studio name + what it does + portfolio list). Deep framework content (brand pillars, business models A/B/C, decision frameworks) lives **only** in the Studio Director prompt.
- The Delivery Orchestrator does not need to know the priority verticals to orchestrate a feature. It needs to know the target project, the feature brief, and the Discovery Brief. That's it.

### D6. Preserve the SD–SA boundary work in full

All of `SD-SA-BOUNDARY-DESIGN.md`'s work relocates cleanly:

- Hard rule 11 (no application code) → Delivery Orchestrator
- Hard rule 12 (no architectural decisions) → Delivery Orchestrator
- Architectural Routing Rules table → Delivery Orchestrator
- `state.decisions[]` field, `madeBy` attribution, D5 escape hatch → Delivery Orchestrator
- SA Delivery Advisory Mode invocation envelope → Delivery Orchestrator
- `verify-spec` consultation hook → unchanged (already in `verify-spec.md`)
- `CLAUDE.md` sub-agent reasons list → updated to name both agents

This is a **relocation**, not a rewrite. The guardrails were always aimed at the orchestrator role; they now live in the file that owns that role.

### D7. Prompt-size budget

**Original aspirational targets (2026-04-24, pre-split):**

- `studio-director.md`: drop from 1,189 → ~350 lines
- `delivery-orchestrator.md`: ~800 lines
- Rationale: each invocation loads only one of these, not both — ~60% reduction in per-session token load for strategy work, ~70% for orchestration work.

**As-shipped sizes (measured at merge):**

- `studio-director.md`: **~245 lines** — beat the target; strategic content is compact.
- `delivery-orchestrator.md`: **~1,360 lines** — larger than the original target because the sibling `ARCHITECTURAL-ROUTING-POLICY-DESIGN.md` (v1.3 routing policy) added the 8-pillar rules, drift-surface contract, and 11 worked examples (~400 lines) that weren't in scope when the target was set.
- Net change from the pre-split monolith (1,189 lines): **+416 lines total** across both files, almost entirely in new policy content that the old single-SD file never carried. The per-session-load win is preserved: strategy work loads 245 lines, orchestration loads 1,360. Neither loads the other's content.

The original ~800-line target remains **aspirational for a future trim pass**. Candidates for reduction: the 11 worked examples (could move to a separate `ROUTING-EXAMPLES.md` reference file), the drift-surface table (could live in the design doc only with a one-line pointer in the orchestrator). Not a priority until the rules stabilise through 2–3 more retrospective cycles.

### D8. The Delivery Orchestrator persona

The orchestrator persona is **operational**, not strategic:

> You are the Delivery Orchestrator of {{STUDIO_NAME}}. You drive features from brief to merged PR via a state-machine. You are precise, concise, and operational. You own state, quality gates, and delegation. You do not make strategic calls (that is the Studio Director) and you do not make architectural calls (that is the Solutions Architect, in Delivery Advisory Mode). You own: wave sequencing, fix-loop scoping, retry budgets, worktree provisioning, state integrity, and keeping {{USER_NAME}} informed. Process decisions are yours; strategy and architecture are not.

This persona is **deliberately small**. The orchestrator is a machine operator, not a thought leader.

### D9. Backward compatibility

- Existing state files (produced under single-SD) remain readable. No schema change is required for this split — the optional `discoveryBrief` field is additive.
- Any skill or command that refers to "studio-director" for orchestration (`/workflow:resume`, `/workflow:explore`, etc.) is updated to reference the Delivery Orchestrator instead. The agent description on the `studio-director` file is updated so Claude Code no longer routes feature briefs to it.
- {{USER_NAME}}'s muscle memory — "ask SD" — continues to work for strategic conversations (same name, right destination). For orchestration, he now says "ask the Delivery Orchestrator" or uses the command triggers.

### D10. No new MCP servers; config changes limited to agent mapping

**MCP servers:** no new ones required. Delivery Orchestrator inherits the same MCP server list SD currently uses for orchestration (`sequential-thinking`, `terraform`, `aws-knowledge-mcp`, `AWS API MCP Server`, `shadcn-mcp-server`, `filesystem`, `playwright`). Studio Director's list can be slimmed (drops `terraform`, `aws-knowledge-mcp`, `shadcn-mcp-server`, `playwright` — not needed for strategy work — keeps `sequential-thinking`, `context7`, `filesystem`).

**Config changes:** limited to **agent-mapping updates** in `.artery/config.json`. `agents.orchestrator` moves from `studio-director` to `delivery-orchestrator`; a new `agents.strategist` slot is added for the Studio Director. Note-text fields referencing the Studio Director in an orchestration context are updated to name the Delivery Orchestrator. **No new config keys** beyond those agent-mapping entries. No orchestration semantics, execution limits, learning settings, or paths change.

## 6. Out of scope

- **Renaming `delivery-orchestrator` to something else** — e.g., `engine-conductor`, `pipeline-runner`. Open for discussion in follow-up; this PR picks the clearest-fit name and ships.
- **Retrofitting existing projects** — Fleet Log, NewsPulse, f1-companion do not retroactively get Discovery Briefs. If {{USER_NAME}} wants to add one for strategic clarity, fine, but it is not gated by this design.
- **Automating the Intake → Orchestration handoff** — the handoff is a deliberate human gesture ("Discovery Brief is ready; hand off"). Automation is a later concern.
- **Changing the Intake Process document** substantively — the phases, owners of 2 and 3, and handoff points remain. `INTAKE-PROCESS.md` gets small updates to name the Delivery Orchestrator and the Discovery Brief; it is not rewritten.
- **Splitting the Solutions Architect** by mode (pre-sales vs Delivery Advisory) — that was considered and rejected in the SA boundary design; it stays one agent with two modes. The two-mode pattern works for SA because the two modes are both technical, on the same change cadence, and narrow. It does not work for SD because strategy and orchestration are unrelated concerns on different cadences. This design respects that asymmetry.

## 7. Acceptance criteria

1. **New agent file** `.claude/agents/delivery-orchestrator.md` exists with the orchestration content migrated from `studio-director.md`, re-personaed per D8, with all SD–SA boundary work (rules 11, 12, Architectural Routing Rules, `decisions[]`) intact.
2. **Trimmed agent file** `.claude/agents/studio-director.md` retains only the strategic persona, responsibilities, frameworks, communication style, strategic rules, and Intake Phase 1 conversation pattern. The file is ≤ ~400 lines.
3. **Discovery Brief template** exists at `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md` matching the format in D2.
4. **`INTAKE-PROCESS.md` updated** to:
   - Name the Delivery Orchestrator (Phases 4 and 5)
   - Reference the Discovery Brief as the Phase 1 output and the Phase 4 input
   - Describe the handoff protocol (D3)
5. **`CLAUDE.md` updated** sub-agent section:
   - Reframe the Studio Director entry to strategic-only
   - Add a Delivery Orchestrator entry with invocation reasons (feature briefs, resume, orchestration resumes)
   - Update any references to "Studio Director" in orchestration context to "Delivery Orchestrator"
6. **State schema updated** — v1.2 adds the optional `discoveryBrief: string | null` field pointing to the brief path. (This PR also lands v1.3 under a separate design — `ARCHITECTURAL-ROUTING-POLICY-DESIGN.md` — adding `pillars` and `driftSurfaces` to `decisions[]`. Both bumps are additive and backward-compatible; absent fields read as null.) Documented in `.artery/STATE-SCHEMA.md`.
7. **Workflow commands audited** — any command that routed work to SD in orchestration mode (`/workflow:resume`, `/workflow:explore` chain) now references Delivery Orchestrator. Strategic-only commands (if any) continue to reference Studio Director.
8. **A worked handoff example** is included in the Delivery Orchestrator file showing how it starts from a Discovery Brief path (similar to the SA worked-example TDR in `solutions-architect.md`).
9. **No functional regressions**:
   - The existing `explore → plan → execute → verify → complete` pipeline runs identically under the new orchestrator
   - SA Delivery Advisory Mode still works — same envelope shape
   - `state.decisions[]` still populated with `madeBy` attribution
   - Existing archived state files still parse (the new `discoveryBrief` field is optional on reads)
10. **A short promotion** to `MEMORY.md` after the PR merges, noting: the split shipped, the Discovery Brief is the handoff asset, and where each agent lives. (Done by Kai post-merge, not part of this PR.)

## 8. Testing strategy

This is a prompt/definition change, not application code. Validation approach mirrors the SD–SA boundary design:

- **Structural review** — each of the 10 ACs is verifiable by reading the resulting files.
- **Dry-run test** — apply the new structure to a hypothetical replay of the foodie-social intake:
  - Is all the Phase 1 work doable by the trimmed `studio-director`? (Should be yes — that's the content that survives.)
  - Does the produced Discovery Brief, handed to `delivery-orchestrator`, contain enough for Phase 4 scaffold to start? (Should be yes — that is the asset's whole purpose.)
  - Would the `delivery-orchestrator` try to make strategic calls during Phase 5? (Rule set says no.)
- **Next-project dogfood** — the next project that enters intake (foodie-social Phase 4, or a new brief) runs end-to-end under the split. Any seams that show up get a follow-up retro.
- **Backward compatibility smoke test** — pick one existing archived state file, confirm a current-code reader still parses it with the v1.2 schema (the absent `discoveryBrief` field reads as null).

## 9. Risks

| Risk | Mitigation |
| --- | --- |
| {{USER_NAME}}'s muscle memory routes feature briefs to `studio-director` out of habit | Update the `studio-director.md` `description` frontmatter to explicitly say "For feature briefs and orchestration, invoke `delivery-orchestrator` instead." Claude Code sub-agent routing respects the description. |
| The Discovery Brief ends up being a ceremonial form filled in perfunctorily | Keep it short (10 sections, most one-liners). Worked examples exist (foodie-social Shaped Brief). The brief must *say* what the project is — if it doesn't, Phase 1 isn't done. |
| Content drift — the strategic framework ends up duplicated across both agents | `docs/STUDIO-CONTEXT.md` holds the shared minimum (D5). Both agents reference it rather than restating. If a future PR adds strategic content to the orchestrator, the review should flag it. |
| Two agents now means double maintenance when studio context changes | In practice, the studio context rarely changes — this is a yearly concern, not a monthly one. And shared refs via `STUDIO-CONTEXT.md` reduce the surface. |
| Existing retrospectives reference "Studio Director absorbed X" — future retros need to be clear which agent absorbed what | Retrospective skill updated to attribute to the specific agent. This is minor. |
| A strategic pivot mid-delivery (Phase 5 reveals the Phase 1 premise was wrong) isn't well-handled | D3 defines the escalation path — orchestrator flags the strategic concern, Studio Director is re-engaged, Discovery Brief is revised. This is a rare event; documenting it is enough for now. |
| The SD–SA boundary work (rules 11, 12, Architectural Routing Rules) is lost in the copy | Mechanical: the migration is a physical move of those sections into `delivery-orchestrator.md`, not a rewrite. Diff review catches any drift. |

## 10. Implementation plan

Single PR, delivered in 9 commits split for review clarity. **As implemented:**

1. **Design doc** (this file) + **Discovery Brief template** at `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md` — commit 1
2. **Create `.claude/agents/delivery-orchestrator.md`** — all orchestration content from current SD, re-personaed per D8, SD–SA boundary work intact — commit 2
3. **Trim `.claude/agents/studio-director.md`** — remove orchestration mode, keep strategic content + Intake Phase 1 pattern + Discovery Brief template reference; update `description` frontmatter to route feature briefs to the orchestrator — commit 3
4. **Update `.artery/STATE-SCHEMA.md`** — v1.2 with optional `discoveryBrief` field — commit 4
5. **Update `docs/INTAKE-PROCESS.md`** — name Delivery Orchestrator, reference Discovery Brief handoff — commit 5
6. **Update `CLAUDE.md`** — split the sub-agent entries — commit 6
7. **Audit workflow commands + SA file** (`.claude/commands/workflow/*.md`, `.claude/agents/solutions-architect.md`) — update orchestration references to Delivery Orchestrator; leave strategic references alone — commit 7
8. **Update `.artery/config.json`** — `agents.orchestrator` points to `delivery-orchestrator`; add `strategist` slot — commit 8
9. **Post-split header notes** on `ORCHESTRATION-DESIGN.md` + `ORCHESTRATION-RESEARCH.md` as lineage markers — commit 9

Each commit stands alone and is reviewable. The PR description summarises the split and links to this design doc and to the sibling SD–SA boundary design as the lineage.

---

## Appendix: The lesson learned

> **Design lesson (2026-04-24):** An agent that does two jobs on different change cadences will over time accumulate content serving both — and every invocation pays the token cost of the content it is not using. When the jobs are also on different trust levels (strategic: {{USER_NAME}} is the client, conversational; delivery: machinery, stateful, autonomous), the case for a structural split is strong.
>
> Heuristic: **if an agent has a "Mode" section ≥ ~30% of its total length, that mode probably wants to be its own agent.** The SD orchestration mode was ~75% of the file. The split is overdue, not premature.
>
> This lesson compounds with the SD–SA boundary lesson (2026-04-19): *the Studio Director was doing the Solutions Architect's job during in-flight delivery*. Both lessons point at the same root: **the Studio Director was doing too much**, and the corrective is structural — not a prompt tweak, not a stricter rule, but a redrawing of the role boundary.
