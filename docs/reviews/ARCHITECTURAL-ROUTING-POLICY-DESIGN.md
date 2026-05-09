# Design: Architectural Routing Policy — Principle-Based, Pillar-Aware

**Feature:** architectural-routing-policy
**Author:** Kai, in collaboration with {{USER_NAME}}
**Date:** 2026-04-24
**Status:** Design + Implementation — approved in chat 2026-04-24, implementation shipped in this same PR (PR #16, commits after `c7b78f3`). Reviewers should treat this as design + implementation, not design-only. The PR description reflects the full scope of shipped changes.
**Related:** `docs/reviews/SD-SA-BOUNDARY-DESIGN.md` (original routing rules), `docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md` (relocation of rules to the Delivery Orchestrator)

---

## 1. Problem statement

The current **Architectural Routing Rules** table in `.claude/agents/delivery-orchestrator.md` (relocated from `studio-director.md` per the SD↔SA boundary work) enumerates six decision classes that must be routed to the Solutions Architect:

1. Model selection or swap
2. Timeout / retry / concurrency limit changes
3. Schema field additions / removals / type changes
4. Algorithm substitutions
5. Library substitution or version pin changes
6. DESIGN.md decision-row edits post-approval

Every row traces to a single feature's fix loop — **NewsPulse clustering-refactor** (Session 3, 2026-04-18). It is a scar collection, not a principled policy.

{{USER_NAME}} flagged this on 2026-04-24:

> These are lessons from previous tasks, but I think they can be defined in a better rule policy. Could you review the decision classes, considering these are the components of software running in prod: application, data, infra, observability, security, CI/CD, any other I may have missed.

The current policy has three structural weaknesses:

### 1.1 Biased sampling

Every row is an *Application* or *AI-integration* concern. Completely absent:

- **Data** — schema changes are mentioned, but data-at-rest, migration strategies, indexing, retention are not. The one schema row is an AI-integration artefact (`articleId: string` → `articleIndex: number` in a structured output parser), not a relational-data decision.
- **Infrastructure** — Terraform module composition, compute choice (EB vs App Runner vs Lambda), VPC design, networking, IAM: **zero mentions**.
- **Observability** — logging, metrics, traces, alert thresholds, dashboards, SLOs: **zero mentions**.
- **Security** — auth model, IAM policy, encryption, PII handling, compliance mapping: **zero mentions**. This is the most glaring — a studio that positions itself on compliance (CQC/GDPR/FCA) has zero architectural-routing coverage for security decisions.
- **CI/CD** — deployment strategy, approval gates, rollback, environment promotion, secrets: **zero mentions**.
- **Integration boundaries** — third-party APIs, webhook contracts, rate-limit handling, vendor auth: **zero mentions**.
- **Performance / Cost** — caching, pagination, cost envelopes: **zero mentions**.

A feature that touches any of the above runs through the orchestrator today with **no structural prompt to route to SA**.

### 1.2 Two axes collapsed into one

The current taxonomy mixes two orthogonal dimensions:

- **Surface** — which part of the system does this touch? (Application, Data, Infra, etc.) Determines *who reviews, what docs drift, what drift surface the TDR must name.*
- **Decision nature** — does the observation force a single correct answer (reactive) or permit multiple viable answers with tradeoffs (generative)? Determines *whether SA must be invoked at all.*

The table lists surfaces ("Model selection", "Timeout changes") but the actual trigger is decision-nature. Hence D5 (the escape hatch) exists as a patch — "oh, actually some of these are reactive, skip the ceremony". That's the policy saying the quiet part out loud: the real rule is about decision nature, not surface.

### 1.3 No pillar attribution in the audit trail

`state.decisions[]` entries record `class` from the six-row enum (`model-swap`, `timeout`, `schema`, etc.). This makes it impossible to answer audit questions like:

- "How often do Data decisions recur across features?"
- "Which pillar accounts for the most orchestrator escape-hatch entries?"
- "Are we systematically under-routing Security decisions?"

A retrospective can't pattern-match weak spots without a structural tag.

## 2. Why this happens (structural causes)

1. **The rule was written in the wake of a retrospective.** SD–SA boundary work (2026-04-19) was triggered by the clustering-refactor review. The author captured exactly the kinds of decisions that showed up there. No deliberate sampling across system components was attempted.
2. **The orchestrator's domain is application delivery on existing projects.** Most feature work touches Application + sometimes Data. Infra and Security tend to land as separate, explicitly-scoped projects ("Terraform spine update", "auth overhaul") where the Solutions Architect is already invoked up-front. The orchestrator rarely *needs* to route Infra/Security mid-feature because those rarely get fixed in a fix-loop. But "rarely" ≠ "never" — and when it does happen, the policy is silent.
3. **Decision nature is the real trigger, but "named surface" is easier to write a table for.** A principle-based rule ("generative → route; reactive → escape hatch") is more abstract and requires judgement every time. A surface-based list ("if this is a model swap, route") is concrete but brittle.

## 3. Goals

- Replace the surface-based flat table with a **principle-based trigger rule** that applies across all eight runtime pillars.
- Retain the **reactive escape hatch** (D5 from the SD–SA boundary design) as the relief valve for data-forced decisions, *scoped per pillar* with **Security explicitly excluded**.
- Make **pillar attribution** first-class: every architectural decision records which pillar(s) it touches, enabling retrospective aggregation and recurring-weak-spot detection.
- Make the **drift-surface contract** explicit per pillar: a TDR (or escape-hatch entry) is not "done" until the pillar-specific drift surfaces are named and — for TDRs — updated in the same commit as the code fix.
- Preserve the worked examples as teaching material, re-labelled by pillar.
- Zero regression: existing `state.decisions[]` entries remain valid; the `pillars` field is additive-optional.

## 4. Non-goals

- **Not adding new agents.** The Solutions Architect still answers in Delivery Advisory Mode; the Delivery Orchestrator still routes. No new roles.
- **Not automating pillar detection.** The orchestrator classifies based on the observation; automation is a later concern.
- **Not gating this on retrospective tooling.** The `pillars` field is useful even if no retro ever queries it; that it becomes queryable is a downstream benefit, not a prerequisite.
- **Not rewriting the SD–SA boundary or the Studio Director / Delivery Orchestrator split.** This design *refines* the routing rule inside the delivery-orchestrator; it does not re-draw agent boundaries.

## 5. Design decisions

Numbered for auditability.

### D1. The eight runtime pillars

The components of software running in production are categorised as follows. Both for classifying decisions and for naming drift surfaces:

| # | Pillar | What lives here | Owner when in doubt |
| --- | --- | --- | --- |
| 1 | **Application** | Business logic, UI, API surface, domain model behaviour, state management, validation strategy | Senior Frontend / Backend / Fullstack |
| 2 | **Data** | Schema, migrations, storage engine, indexing, retention, query patterns, seed data | Senior Backend |
| 3 | **Infrastructure** | Compute, network, DNS, IaC modules, scaling, cost envelope, VPC, regions | Senior DevOps |
| 4 | **Observability** | Logging, metrics, traces, alerting, dashboards, SLOs, runbooks | Senior DevOps (collaborating with the owning engineer) |
| 5 | **Security** | AuthN/AuthZ, secrets, encryption, IAM, TLS, threat model, compliance mapping (GDPR, CQC, FCA) | Solutions Architect + Legal-Compliance-Advisor |
| 6 | **CI/CD** | Pipeline stages, gating, deployment strategy, rollback, environments, branch protection, secrets injection | Senior DevOps |
| 7 | **Integration** | Third-party APIs, webhooks, event contracts, rate-limit handling, vendor auth, API versioning | Senior Backend |
| 8 | **Performance/Cost** | Caching, pagination, cost ceilings, throughput targets, latency budgets | Tech Lead (cross-cutting) |

Naming: these are the **pillars** in all documentation and tooling. Pillars are multi-select — a decision can touch two or more (e.g., an OAuth change is Security + Application + Integration).

### D2. The single trigger rule — decision nature, not surface

The current flat table is replaced by **one principle-based rule**:

> **Any change with a *generative choice* — i.e., multiple viable options with non-obvious tradeoffs — must be routed to the Solutions Architect in Delivery Advisory Mode, regardless of which pillar it touches.**
>
> A **reactive change** — where the observation dictates a single correct answer (the data forces the value) — may be made by the orchestrator under the D5 escape hatch, **except in the Security pillar** (see D4).

Surface-agnostic. Scales to any pillar. The judgement test is the same regardless of whether the change is a model swap, a Terraform instance type, a log level, or an IAM scope.

### D3. Pillar-aware context envelope

The SA Delivery Advisory invocation envelope gains a `Pillars` field (mandatory, multi-select):

```
[Delivery Advisory] <one-line question>

Feature: <slug>
Phase: <execute|verify|fix>
Fix loop: <N>/<max>
Pillars: <application, data, infrastructure, observability, security, ci-cd, integration, performance-cost — pick one or more>

Observation:
<what was observed>

Constraints:
- <hard constraint 1>
- <hard constraint 2>

Alternatives considered:
1. <alt A> — <pros/cons>
2. <alt B> — <pros/cons>

Relevant files:
- <path>

Decision needed: <what exactly you need from SA>

Drift surfaces (per pillar — SA's TDR §5 must address):
- <pillar>: <expected drift surface>
- <pillar>: <expected drift surface>

Instructions: Produce a TDR at docs/features/<slug>/decisions/TDR-<NNN>.md
on the feature branch. Follow the format in your Delivery Advisory Mode section.
```

The orchestrator supplies the pillars because it knows the feature's context; SA validates and may add pillars the orchestrator missed.

### D4. The reactive escape hatch — scoped per pillar, Security excluded

D5 of the SD–SA boundary design (reactive escape hatch) is retained, *but the policy is tightened per pillar*:

| Pillar | Escape hatch available? | Reasoning |
| --- | --- | --- |
| Application | Yes | Assertion mismatches, off-by-one corrections, literal string fixes — some decisions are truly data-forced |
| Data | Yes, but rare | Adding a field is almost always generative (naming, type, nullable, indexed, default). Reactive case: restoring an accidentally-dropped column to its pre-drop definition |
| Infrastructure | Yes, but rare | Most infra involves tradeoffs. Reactive case: reverting a broken IaC change to the last-known-good variable |
| Observability | Yes | Adding an existing log line at a discovered hot path; raising retention past a known compliance floor |
| **Security** | **No. Ever.** | Every security change is generative by definition. "Raise session TTL from 1h to 8h because users complain" is not reactive — it's a risk tradeoff. Security changes always require SA (and, where compliance is implicated, Legal-Compliance-Advisor). |
| CI/CD | Yes | Re-enabling a check that was accidentally disabled; bumping a job timeout past observed duration |
| Integration | Yes, but rare | API version bumps where the new version is mandatory (vendor deprecation); rate-limit retry changes dictated by upstream docs |
| Performance/Cost | Yes | Raising a cache TTL to observed request cadence; bumping a pagination default to an observed item count |

**Rule (hard):** If any pillar in the decision's `pillars` list is `security`, the escape hatch is unavailable. The orchestrator must route to SA, regardless of whether the change *looks* reactive. Security is the only pillar with this hard exclusion.

### D5. Explicit non-triggers (what the orchestrator decides alone)

The current rule only lists "what you still own" as a sidebar. Promote it to a first-class **Non-triggers** section — these are **never** architectural decisions, regardless of pillar:

- Wave ordering, parallelism within a wave, retry budgets (pure orchestration process)
- Commit messages, branch naming, PR descriptions (presentation)
- Which specialist agent gets a fix task (routing, not architecture)
- Test assertion corrections where the test is wrong and the code is right (mechanical correction)
- Lint / format autofixes
- Doc-only updates that do not change recorded decisions (pure transcription)
- Worktree provisioning, merge-back, cleanup (orchestration process)
- State file updates (orchestration process)

These get done immediately, no SA consultation, no `state.decisions[]` entry.

### D6. The drift-surface contract (per pillar)

Every TDR's §5 Consequences, and every escape-hatch `decisions[]` entry's commit, must name drift surfaces appropriate to the pillar(s):

| Pillar | Drift surfaces to name |
| --- | --- |
| Application | DESIGN.md decision rows; affected modules; any API contract (OpenAPI / GraphQL schema) |
| Data | `schema.prisma` / migration files; DESIGN.md Data Model; seed data if behaviour changes |
| Infrastructure | Terraform module path(s); IaC variable defaults; cost envelope (if material); DESIGN.md Infrastructure Topology |
| Observability | Logging config; metric names; alert/dashboard definitions; runbook (if alerting changes) |
| Security | IAM policy files; auth middleware; threat model doc; DESIGN.md Security section; compliance mapping (where relevant) |
| CI/CD | Workflow files; branch protection rules; deploy approval gates; rollback runbook |
| Integration | Contract doc / OpenAPI spec; retry policy config; vendor-specific config; DESIGN.md Integration Points |
| Performance/Cost | Cache config; pagination defaults; cost ceilings noted in DESIGN.md |

A decision is not "done" until its drift surface has been updated in the same commit as the code fix (for TDRs) or, for escape-hatch entries, noted in the `decisions[]` entry's `driftSurfaces` field so a future retro can verify.

### D7. State schema v1.3 — `pillars` and `driftSurfaces` on `decisions[]`

Additive, non-breaking extension to `state.decisions[]`:

```jsonc
{
  "id": "TDR-003",
  "title": "Raise RDS instance class to db.t4g.medium under sustained load",
  "class": "infrastructure",                     // NEW: class is now the pillar, or "multi" when > 1
  "pillars": ["infrastructure", "performance-cost"],  // NEW: multi-select, mandatory
  "madeBy": "solutions-architect",
  "madeAt": "2026-05-01T14:00:00Z",
  "phase": "verify",
  "fixLoopIteration": 1,
  "summary": "Upgrade from db.t4g.small to db.t4g.medium; SLO breach under 50 req/s steady load",
  "artefact": "docs/features/rds-upgrade/decisions/TDR-003.md",
  "rationale": null,
  "driftSurfaces": [                              // NEW: pillar-specific
    "infrastructure/rds.tf (variable default)",
    "DESIGN.md §8 Infrastructure Topology",
    "cost ceiling updated in DESIGN.md §NFR"
  ]
}
```

Changes:

- `class` — retain, but semantically is now the **primary pillar** (or `"multi"` when the decision spans ≥ 2 pillars). The old enum values (`model-swap`, `timeout`, etc.) remain valid for historical archived entries but are deprecated for new entries.
- `pillars: string[]` — **new, mandatory on new entries**. Minimum length 1. Values from the 8-pillar enum.
- `driftSurfaces: string[]` — **new, recommended**. Free-form strings naming drift surfaces. Soft-required; the retrospective skill flags entries without drift surfaces named.

**Backward compatibility:** existing archived state files continue to parse. The schema doc notes that new entries should use the pillar enum for `class` and must populate `pillars`. Historical entries with `class: "model-swap"` etc. are valid as archival data and should not be rewritten.

### D8. Retrospective consumes pillars

The retrospective skill (Tech Lead, `/workflow:retrospective`) gains a section:

> **Decisions by pillar:** aggregates `state.decisions[]` by pillar for this feature. Flags:
> - Any pillar with ≥ 2 escape-hatch entries (potential under-routing signal)
> - Any decision with Security in `pillars` and `madeBy: delivery-orchestrator` (rule violation — Security has no escape hatch, should be escalated)
> - Any TDR with no `driftSurfaces` named (drift-surface contract breach)
> - Pillar distribution vs the feature's expected surface (a feature shipped that was supposed to be Application-only but recorded 4 Infra decisions — signal the explore phase missed something)

This is the audit trail {{USER_NAME}} asked for: recurring weak spots become visible over time, not just as per-feature noise.

### D9. Worked examples retained, re-labelled by pillar

The current worked examples (model-swap escape hatch, timeout reactive vs generative, test assertion fix) are kept as teaching material in the agent prompt, but each is tagged with its pillar(s) so the reader sees the pattern — not just a rule in the abstract.

### D10. Solutions Architect receives the policy update

The SA agent file (`.claude/agents/solutions-architect.md` § Delivery Advisory Mode) is updated to:

- Accept the new `Pillars` field in the context envelope
- Produce TDRs that include a **Pillars** front-matter field
- Validate pillar attribution (SA may add pillars the orchestrator missed)
- Name drift surfaces per pillar in §5 Consequences (pillar-table referenced)
- **Refuse to enter Delivery Advisory Mode for a Security-pillar decision without the Legal-Compliance-Advisor in the loop** — this is the enforcement of D4's hard rule, on the SA side (defence in depth).

## 6. Out of scope

- Automating pillar detection from observations (future retrospective work)
- A tooling layer that reads `decisions[]` across features for studio-wide audits (future)
- Changes to the Studio Director's strategic role — this is entirely within the delivery-orchestrator ↔ SA boundary
- Rewriting archived retrospectives or state files to backfill `pillars` attribution (archival is archival)
- Reclassifying the existing six `class` enum values — deprecated but valid

## 7. Acceptance criteria

1. **`delivery-orchestrator.md` § Architectural Routing Rules** rewritten to:
   - State the single trigger rule (D2) at the top
   - Enumerate the 8 pillars (D1) with one-line descriptions
   - Enumerate explicit non-triggers (D5)
   - Include the pillar-scoped escape hatch table (D4) with the Security hard-exclusion
   - Include the drift-surface contract per pillar (D6)
   - Retain worked examples (D9), re-labelled by pillar
   - Retain the invocation envelope (D3) with the new `Pillars` and `Drift surfaces` fields
2. **State schema v1.3** (`STATE-SCHEMA.md`) documents:
   - `pillars: string[]` as mandatory on new entries, enum = 8 pillars
   - `driftSurfaces: string[]` as recommended
   - `class` enum deprecation note — historical values valid, new entries use pillar names or `"multi"`
   - Backward compatibility confirmation (old entries still parse)
3. **Solutions Architect agent** (`.claude/agents/solutions-architect.md`) updated per D10:
   - Delivery Advisory Mode accepts `Pillars` field
   - TDR format includes `**Pillars:**` front-matter
   - Drift-surface table referenced in §5 Consequences guidance
   - Security no-escape-hatch enforcement noted on the SA side
4. **Retrospective skill** (`.claude/commands/workflow/retrospective.md`) gains a "Decisions by pillar" section per D8.
5. **`verify-spec.md`** fix-list classification columns include pillar tagging — the Tech Lead classifies each blocking issue by pillar alongside implementation-vs-architectural-vs-reactive.
6. **Worked examples** in the Delivery Orchestrator file cover at least four pillars (Application, Data, Infrastructure, Security) so the principle is visible across the surface area, not just the historical clustering-refactor context.
7. **No functional regression:**
   - SA Delivery Advisory Mode still works end-to-end
   - Existing `state.decisions[]` entries (with old `class` values) still parse
   - The D5 escape hatch still works for non-Security pillars
   - All SD↔SA boundary guarantees from PR #15 preserved
8. **Design doc** (this file) committed to `docs/reviews/`.

## 8. Testing strategy

Prompt/definition changes — validated by file review:

- Each of the 7 ACs is verifiable by reading the resulting files.
- **Forward-reference test:** apply the new rule to the clustering-refactor retrospective in hindsight. Do the re-classified decisions have correct pillars? Does the Security-no-escape-hatch rule correctly say "not applicable" (no security decisions in that retro)? Expected: yes.
- **Coverage test:** for each pillar, synthesise a plausible decision and verify the new rule routes it correctly. For Security: confirm the orchestrator's path leads to SA + Legal-Compliance-Advisor invocation, not escape hatch.
- **Schema parse test:** confirm a v1.1 archived state entry (old `class` enum) and a v1.3 new entry both parse under the updated schema.

## 9. Risks

| Risk | Mitigation |
| --- | --- |
| Pillar attribution becomes a judgement call the orchestrator gets wrong | Multi-select is forgiving (over-tagging is fine); SA validates and may add missed pillars; retrospective flags mis-tagged entries over time |
| The Security no-escape-hatch rule blocks legitimate mechanical security changes | The escape hatch was never the right answer for security — anything that looks mechanical (re-enable an accidentally-disabled check) still goes through SA, which can produce a minimal TDR in minutes. The cost is small; the protection is large. |
| Eight pillars feels like overkill for small features | Most features touch 1–2 pillars. The rule says "any generative change, any pillar" — the pillars are categorisation, not a gate that widens scope. |
| TDRs drift out of sync with drift-surface contract (TDR §5 names surfaces but the commit doesn't update them) | Verify-spec Tech Lead review checks this; retrospective flags missing drift-surface updates; same-commit requirement makes drift visible in the commit diff |
| Old `class` enum values linger in `state.decisions[]` after the change | Acceptable — historical data is historical. The schema doc explicitly says don't rewrite. New entries use the new enum. |
| The principle-based rule requires more judgement per invocation than a flat table | True, but the judgement test ("generative vs reactive, any pillar") is simpler than memorising six arbitrary rows. Worked examples teach the pattern. |

## 10. Implementation plan

Single PR (this one, `docs/sd-orchestrator-split`). Three commits:

1. **Design doc** (this file) — commit
2. **Rewrite the Architectural Routing Rules section** in `delivery-orchestrator.md` + update `solutions-architect.md` Delivery Advisory Mode + bump state schema to v1.3 — commit
3. **Update `verify-spec.md` and `retrospective.md`** to reference pillars — commit

Each stands alone. The PR description will be updated to note the additional design + implementation.

---

## Appendix — The lesson compounded

This is the *third* design in a short sequence that traces the same pattern:

1. **SD↔SA boundary (2026-04-19, PR #15)** — Studio Director was absorbing SA's architectural work during delivery. Fix: route architectural decisions to SA in Delivery Advisory Mode.
2. **SD / Delivery Orchestrator split (2026-04-24, this PR's main body)** — Studio Director was carrying both strategic and orchestration responsibilities in one prompt. Fix: split into two agents with a named handoff asset (Discovery Brief).
3. **Architectural routing policy rewrite (this design, same PR)** — the routing rule itself was scar tissue from one retrospective, biased toward Application/AI-integration, blind to 5 of 8 pillars. Fix: principle-based trigger + pillar attribution + drift-surface contract.

Root cause common to all three: *ad-hoc growth around a retrospective produces rules that solve the last problem rather than the general class*. The corrective is structural — redraw boundaries, redesign taxonomies, make attribution first-class in the data model.

The next retrospective will read `decisions[]` by pillar and — for the first time — detect if any pillar is being systematically under-routed. That's the audit trail {{USER_NAME}} asked for.
