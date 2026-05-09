# Discovery Brief: <Project Name>

> **What this is:** The canonical client-intent artefact. Produced by the Studio Director at the end of Intake Phase 1 (Discovery). Handed to the Delivery Orchestrator at the start of Intake Phase 4 (Scaffold). The single compact document that captures *what the client wants, who for, why now, and what the studio's strategic assessment is*.
>
> **Where it lives:** `docs/intake/<project-slug>/DISCOVERY-BRIEF.md` in the target project (or in the intake workspace until the project repo exists).
>
> **How long it is:** One to two pages. If it is longer, you have mixed intake work into it that belongs in the Solution Design (SA) or the PRD (PM).
>
> **Who reads it:** Studio Director (owner), Delivery Orchestrator (primary consumer), Solutions Architect (reference), Product Manager (reference), {{USER_NAME}} (approver).

---

**Slug:** `<project-slug>`
**Author:** Studio Director
**Date:** `<UTC ISO 8601 — e.g., 2026-04-24T14:00:00Z>`
**Status:** Draft | Approved | Superseded
**Intake source:** `client:<name>` | `{{STUDIO_HANDLE}}-internal` | `partnership:<name>`

## 1. Opportunity
<2–3 sentences: what, for whom, why now.>

## 2. Target user
<Persona: name, context, pain point, current workaround. One short paragraph or a 4-line bullet block.>

## 3. Core value proposition
<One sentence. The single thing this product does better than the next alternative.>

## 4. MVP scope (3–5 items)
1. <Item — one line>
2. <Item — one line>
3. <Item — one line>

## 5. Explicitly out of scope for MVP
- <Item — things clients tend to ask for that we are deliberately cutting>
- <Item>

## 6. Success metrics
- Primary: <the one metric that tells us this is working>
- Secondary: <one or two supporting metrics>

## 7. Constraints
- Budget / appetite: <fixed-time / fixed-scope / both — and rough envelope>
- Timeline: <hard dates or soft targets>
- Regulatory: <if any — GDPR, CQC, FCA, DMCC Act, EU DPP, etc.>
- Technical non-negotiables: <if any — e.g., must integrate with X, must run on UK region>

## 8. Strategic fit ({{STUDIO_NAME}})
- Vertical alignment: <priority vertical — healthcare / logistics / retail / fintech / manufacturing / dev-tooling>
- Reusable IP opportunity: <pattern / module / capability that this build contributes to the studio IP>
- Go/no-go: ✅ Accept | 🔄 Reshape | ❌ Decline
- Reasoning: <1–2 sentences>

## 9. Referenced assets
- Solution Design: `<path>` (Phase 2 output — add link when produced)
- PRD: `<path>` (Phase 3 output — add link when produced)
- Market landscape: `<path>` (optional, if produced during intake)
- Other intake artefacts: `<paths>`

## 10. Handoff notes for the Delivery Orchestrator
<Free-form block. Anything the strategist wants the orchestrator to know:>

- Decisions already taken during intake (e.g., "client has confirmed AWS over Vercel")
- Preferred delivery cadence (e.g., "ship Phase 1 of the PRD in two weeks, then review")
- Known risks the orchestrator should be alert to
- Mode hints per feature (e.g., "scaffold = sprint; taste-vector = studio")
- Specific PRD stories or features to start with
- Anything surprising, fragile, or unusual about this engagement

---

## Changelog

- `<date>` — Draft v0.1 (Studio Director)
- `<date>` — Approved ({{USER_NAME}})
- `<date>` — Revised following Phase N insight (if/when applicable)
