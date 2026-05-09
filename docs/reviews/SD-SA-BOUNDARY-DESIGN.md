# Design: Studio Director ↔ Solutions Architect Boundary

**Feature:** sd-sa-boundary-audit
**Author:** Kai (studio research), in collaboration with {{USER_NAME}}
**Date:** 2026-04-19
**Status:** Implementation in progress
**Related:** `docs/reviews/2026-04-19-newspulse-retros-review.md`, `.artery/retrospectives/clustering-refactor.md`

---

## 1. Problem statement

Across three consecutive NewsPulse deliveries (article-search #28, reading-engagement #31, clustering-refactor #34), the Studio Director (SD) has been absorbing work that structurally belongs to the Solutions Architect (SA). The clustering-refactor retrospective called this out explicitly:

> Throughout this feature, the Studio Director agent executed work that properly belongs to the Solutions Architect: diagnosing the Gemini model edge case, proposing alternatives (`gemini-2.0-flash` vs `gemini-2.5-flash`), editing DESIGN.md technical decisions, making architectural calls on timeout values, and debugging the `thinkingBudget: 0` failure mode. This conflates orchestration with architecture.

The risk is that the more SD absorbs, the less SA is exercised, the more SD looks like the default answer — a drift toward a monolithic role that undoes the specialisation that makes the studio work.

## 2. Why it happens (structural causes)

A close reading of the current agent definitions shows this is not a prompt-hygiene problem, it is a structural one:

1. **SD's Orchestration Mode is ~900 lines of operational detail.** Once SD enters orchestration, it lives there for the duration of the feature. Inside that mode there is **no rule** telling SD *when an architectural question arises during execute/verify/fix, route it to SA*. The existing rule 6 ("Use the Solutions Architect — for technical scoping and effort estimation") was written for intake, not in-flight delivery.
2. **SA has no mode for in-flight technical consultation.** SA's Core Responsibilities and Solution Design Output Format are shaped entirely around pre-sales and discovery (15-section Solution Design Document, Shape Up pitch, effort estimates). There is no lightweight "a decision came up mid-delivery, give me a call" pattern defined. So SD has nowhere well-defined to route to, even if it wanted to.
3. **SD's hard constraints (rules 7 and 11) prohibit writing application code** but are silent on **architectural decisions**. A model swap, timeout change, or schema field removal is not "application code" in the narrow sense — it is a technical decision. SD's hard constraints don't currently forbid it.
4. **State captures no decisions.** The state file tracks tasks, approvals, review results, and errors, but has no `decisions[]` field. Architectural decisions made during execution are therefore **invisible** — no paper trail, no attribution, no signal when SD is absorbing work.
5. **The workflow commands don't prompt for SA consultation.** `verify-spec`, `execute-task`, and the fix-loop protocol inside `studio-director.md` do not explicitly instruct "if a fix requires an architectural decision, consult SA before proceeding". The current default path is: SD sees the failure → SD decides → SD instructs the engineer.

## 3. Goals

- Make it structurally easier for SD to route than to absorb.
- Give SA a first-class, lightweight mode for in-flight consultation.
- Make every architectural decision during delivery auditable so drift is detectable.
- Preserve SD's orchestration authority — this is not about taking power away, it is about sharpening the handoff.

## 4. Non-goals

- This is **not** an attempt to make SA into a delivery agent. SA does not execute tasks, write code, or ship commits — it still advises.
- This is **not** a workflow change for retro/plan/explore phases — those already delegate correctly (SA owns explore; TL owns plan/verify).
- This does **not** change the agent roster, model selection, or MCP server configuration for either agent.

## 5. Design decisions

Numbered for auditability.

### D1. Introduce "Delivery Advisory Mode" as a first-class SA mode

SA gains a second mode alongside its existing pre-sales/discovery mode: **Delivery Advisory Mode**, entered when SD delegates a technical question during an active orchestration. Characteristics:

- **Input:** a narrowly-scoped technical question with context envelope (the feature slug, the failing observation, the constraint set, the proposed alternatives SD has considered).
- **Output:** a short **Technical Decision Record (TDR)** — 1-page, 6 named sections — not a 15-section Solution Design Document. Bounded to what a fix loop needs.
- **Turn-around:** minutes, not hours. Synchronous within the orchestration.
- **Artefact:** written to `docs/features/<slug>/decisions/TDR-<NNN>.md` *on the target project's feature branch*. Decisions live with the code, not in the agents repo.
- **State:** recorded in `state.decisions[]` with `id`, `madeBy`, `madeAt`, `summary`, `artefact`.

This gives SD a well-defined destination for "a technical call just came up mid-feature" — which today does not exist.

### D2. Add explicit routing rules to SD, not just prohibitions

SD gains a new subsection, **Architectural Routing Rules**, that enumerates the decision classes that must be routed to SA during orchestration. The classes are drawn directly from the clustering-refactor evidence:

- Model selection or swap (LLM, library, algorithm choice)
- Timeout, retry, or concurrency limit changes
- Schema field additions, removals, or type changes
- Algorithm changes (e.g., "stop indexing by URL, start indexing by position")
- Library substitution or version pin changes
- Any DESIGN.md decision row edit post-approval

Each class has a "what SD should do" line. The default is: **stop, write the question, delegate to SA, record the decision, continue**.

### D3. SD gets hard rule 12: "The orchestrator does not make architectural decisions"

Parallel to rule 11 (no application code). The rule reads:

> **The orchestrator does not make architectural decisions.** In orchestration mode, you may not make first-call architectural decisions (model selection, timeout values, schema changes, library choices, algorithm substitutions). Such decisions must be delegated to the Solutions Architect via Delivery Advisory Mode and recorded in `state.decisions[]`. You may make *process* decisions (retry budgets, wave ordering, fix-task scoping, escalation to {{USER_NAME}}).

Process vs architecture is the dividing line. It is testable.

### D4. State schema gains `decisions[]`

Additive. No breaking change. Enables:

- Attribution (who made the call)
- Auditability (did SD absorb or route?)
- Future pattern extraction (which decision classes recur?)

### D5. Escape hatch for trivially-scoped fixes

The orchestrator cannot be blocked by SA on things like "change a 30s timeout to 60s because the log says the operation takes 45s". A purely **reactive** decision (the data forces the value) vs a **generative** one (the data permits multiple values) has a different weight.

Rule: if the fix has **one obvious correct value dictated by the observed failure** (e.g., the log shows a request takes 45s, the timeout is 30s, the only sensible change is to raise the timeout past 45s with a small margin), SD may make the call and **record it in `state.decisions[]` with `madeBy: "studio-director"` and a `rationale` explaining why no generative choice existed**. SA may review these post-hoc and flag any that should have been routed.

This prevents ceremony overhead while preserving the audit trail. The escape hatch is self-monitoring: if SA later says "that should have been mine", the `decisions[]` entry is the evidence.

### D6. `verify-spec` and the fix-loop protocol name the consultation hook

Silent by default is how we got here. The Tech Lead's verify pass and the SD's fix-loop section now **explicitly** name: "if the fix requires an architectural decision (see SD rule 12), invoke Solutions Architect in Delivery Advisory Mode before creating fix tasks."

### D7. No new agent, no new MCP server, no new config

Delivery Advisory Mode is a **pattern**, not a new agent. SA already exists, has the right persona, has the right tools. The change is a new section in the prompt that defines the mode's shape and a new output artefact format (TDR).

## 6. Out of scope

- Changing SA's pre-sales mode or output formats
- Changing SD's strategic-advisory (non-orchestration) behaviour
- Retrofitting old retrospectives with `decisions[]`
- A full ADR process for the {{REPO_HANDLE}} repo itself (separate thing)
- Runtime fallback chains for Gemini models (that's the NewsPulse-repo Session 3 item)

## 7. Acceptance criteria

1. **SA has a documented Delivery Advisory Mode** with:
   - Trigger conditions
   - Expected input shape (context envelope)
   - Expected output shape (1-page Technical Decision Record, 6 named sections)
   - Target location for the TDR artefact
2. **SD has explicit Architectural Routing Rules** listing at least 6 decision classes that must be routed to SA during orchestration, with actions per class.
3. **SD has hard rule 12** (the orchestrator does not make architectural decisions), parallel in form to existing rule 11.
4. **SD has an escape-hatch definition** (D5) for trivially-reactive decisions, with a mandatory recording requirement.
5. **State schema v1.1** adds a `decisions[]` field (additive, non-breaking), documented in `.artery/STATE-SCHEMA.md` with field meanings.
6. **`verify-spec.md`** explicitly references the SA consultation hook during fix loop creation.
7. **`studio-director.md` fix-loop section** references the SA consultation hook and the `decisions[]` state recording step.
8. **`CLAUDE.md`** sub-agent section for Solutions Architect lists Delivery Advisory Mode as an invocation reason.
9. **A worked example TDR** is included in the SA definition so the model has a concrete template to match, not just a schema.
10. **No functional regressions**: existing `explore → plan → execute → verify` path still works; existing Solution Design Document output still works for pre-sales; `state.decisions` is optional on reads (old state files without it still parse).

## 8. Testing strategy

This is a prompt/definition change, not application code. The validation approach:

- **Structural review**: each of the 10 ACs is testable by reading the resulting files.
- **Forward-reference test**: apply the new rules to the clustering-refactor retrospective in hindsight — would SD, under the new rules, have routed the `thinkingBudget: 0` investigation to SA? The rules are written so the answer is yes.
- **Next-feature dogfood**: the next NewsPulse feature (or any feature) is the real test. The retrospective will specifically flag any architectural decisions recorded as `madeBy: "studio-director"` without an escape-hatch rationale.

## 9. Risks

| Risk                                                                          | Mitigation                                                                                   |
| ----------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| Ceremony overhead — every tiny call round-trips through SA, slows delivery    | D5 escape hatch for reactive decisions; TDR format is deliberately small (1 page, 6 sections) |
| SA becomes a bottleneck across parallel features                              | SA operates as a fresh sub-agent per invocation (Claude Code model); no shared queue         |
| SD forgets to record decisions in `state.decisions[]` (back to invisibility)  | Fix-loop protocol and rule 12 both name the recording step; verify-spec checks it             |
| The "architecture vs process" line is fuzzy in practice                       | Routing rules list explicit decision classes; escape hatch (D5) handles the genuinely reactive case; retrospective catches drift |
| Existing retrospectives reference the absence of this — future retros will reference the *presence* but not its effectiveness | Dogfood test is next feature; revisit in a follow-up retro after 2 deliveries under the new rules |

## 10. Implementation plan

Single PR, commits split for review clarity:

1. Design doc (this file)
2. `solutions-architect.md`: add Delivery Advisory Mode section + worked-example TDR
3. `studio-director.md`: add Architectural Routing Rules section + hard rule 12 + fix-loop hook
4. `.artery/STATE-SCHEMA.md`: bump to v1.1, document `decisions[]` field
5. `.claude/commands/workflow/verify-spec.md`: reference SA consultation hook in fix-loop
6. `CLAUDE.md`: update sub-agent invocation reasons for SA

Each commit is reviewable independently. The PR description summarises the shape and links to the clustering-refactor retro as the evidentiary basis.
