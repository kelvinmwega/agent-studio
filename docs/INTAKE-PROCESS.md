# Product Intake Process: From Vague Idea to Buildable Features

> **Status:** Active<br>
> **Author:** Kai + {{USER_NAME}}<br>
> **Date:** 2026-04-11 (updated 2026-04-24 for the Studio Director / Delivery Orchestrator split)<br>
> **Context:** The orchestration engine (Engine Phases A–D) handles feature-level delivery: brief → design → plan → execute → verify → PR. But features don't appear from nowhere. Before the engine can run, someone needs to turn a vague client idea into shaped, scoped, prioritised work. This document defines that upstream process — *Intake Phases 1–5*, which are separate from and upstream of the engine's delivery phases.
>
> **The handoff asset:** As of 2026-04-24, the canonical artefact that carries client intent from intake into delivery is the **Discovery Brief** (`docs/intake/<slug>/DISCOVERY-BRIEF.md`, template at `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`). Phase 1 produces it; Phase 4 consumes it.
>
> **Who owns what after the split:** Strategic / intake work belongs to the **Studio Director** (`studio-director`). Delivery orchestration belongs to the **Delivery Orchestrator** (`delivery-orchestrator`). See `docs/reviews/SD-ORCHESTRATOR-SPLIT-DESIGN.md` for the design rationale.

---

## The Problem

A client says:

> "I want a foodie social platform with user taste intelligence."

That's not a brief. That's a napkin sketch. The orchestration engine can't work with it — there's no target project, no architecture, no data model, no user stories. Between the napkin and the first feature PR, there's a critical phase: **intake**.

Intake is conversational. It's requirements gathering, strategic evaluation, and scope negotiation — all happening through structured back-and-forth with the client. The output is a PRD that the Studio Director's orchestration mode can consume feature-by-feature.

---

## The Intake Pipeline

```
Client idea (vague)
  │
  ▼
Phase 1: Discovery (Studio Director)
  │  ↕ client conversation (2-4 rounds)
  ▼
★ Discovery Brief (docs/intake/<slug>/DISCOVERY-BRIEF.md)
  │
  ▼
Phase 2: Solution Design (Solutions Architect)
  │  ↕ client conversation (1-3 rounds)
  ▼
Phase 3: Product Breakdown (Product Manager)
  │  ↕ client review (1-2 rounds)
  ▼
Discovery Brief + Solution Design + PRD
  │  ―― human handoff ("Discovery Brief is ready at <path>") ――
  ▼
Phase 4: Scaffold (Delivery Orchestrator — sprint mode)
  │
  ▼
Phase 5+: Feature delivery (Delivery Orchestrator — studio/sprint mode per feature)
  │  ← repeat per feature
  ▼
Shipped MVP
```

Phases 1-3 are **human-centric** — they involve the client (or {{USER_NAME}} acting as the client for {{STUDIO_NAME}}'s own products). The output of Phase 3 is the boundary where the client hands off and the autonomous engine takes over.

Phases 4+ are **engine-centric** — the **Delivery Orchestrator** orchestrates delivery with approval gates at design, plan, and PR stages. The Studio Director is out of the loop during delivery unless the orchestrator escalates a strategic concern.

### The Discovery Brief — the handoff boundary

The Phase 1 output is a **Discovery Brief** at `docs/intake/<slug>/DISCOVERY-BRIEF.md` (template: `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`). It is the canonical client-intent artefact:

- Produced by the Studio Director at the end of Phase 1 and approved by {{USER_NAME}}.
- One to two pages; 10 named sections (opportunity, target user, value proposition, MVP scope, out-of-scope, success metrics, constraints, strategic fit, referenced assets, handoff notes).
- Read by the Solutions Architect (Phase 2) and Product Manager (Phase 3) as strategic reference.
- The **first file** the Delivery Orchestrator reads when invoked (Phase 4+). Everything downstream — Solution Design, PRD, DESIGN.md — is referenced from within the brief.

If Phase 1 produces no Discovery Brief, Phase 4 is working blind. Don't skip it.

---

## Phase 1: Discovery

**Who:** Studio Director (`studio-director`)
**Duration:** 2-4 conversation rounds with the client
**Output:** `docs/intake/<slug>/DISCOVERY-BRIEF.md` + go/no-go recommendation

### What Happens

The Studio Director acts as a business analyst / product strategist. The goal is to transform the vague idea into a shaped brief by drawing out:

1. **The real problem** — What's broken today? Who has this problem? Why now?
2. **The user** — Who are we building for? What's their context, skill level, frequency of use?
3. **The business model** — How does this make money? Who pays?
4. **The competitive landscape** — What already exists? Why would someone choose this?
5. **The constraints** — Budget, timeline, regulatory, technical limitations
6. **The appetite** — How much are we willing to invest before validating? (Fixed time, not scope)

### The Conversation Pattern

The Studio Director doesn't ask all questions at once. It runs a structured interview in rounds:

#### Round 1: Understand the Vision

**Studio Director asks:**
- What's the core idea in one sentence?
- Who is the target user? Paint me a picture of their typical day.
- What's the single most important thing this product does for them?
- What exists today that they're using instead (even if it's not a direct competitor)?
- Why is now the right time to build this?

**Client provides:** Raw answers, probably rambling, full of assumptions.

**Studio Director produces:** A one-page "Understanding Check" — restating the idea, the user, and the opportunity in structured form. The client confirms or corrects.

#### Round 2: Explore the Edges

**Studio Director asks:**
- What does the MVP look like? If you could only launch with 3 features, which 3?
- What does success look like in 6 months? What metric tells you this is working?
- What's the most technically risky part of this idea?
- Are there regulatory concerns? (Data privacy, food safety, content moderation, etc.)
- What's the budget/appetite? Are we building a prototype, an MVP, or a full product?

**Client provides:** More considered answers, starts self-editing.

**Studio Director produces:** A **Discovery Brief** — structured document at `docs/intake/<slug>/DISCOVERY-BRIEF.md`, matching the template at `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`. The shape is:

```markdown
## Discovery Brief: <Product Name>

### Opportunity
<2-3 sentences: what, for whom, why now>

### Target User
<Persona: name, context, pain point, current workaround>

### Core Value Proposition
<One sentence: the thing this product does better than anything else>

### MVP Scope (3-5 features)
1. <Feature — one line>
2. <Feature — one line>
3. <Feature — one line>

### Explicitly Out of Scope for MVP
- <Thing the client mentioned but we're cutting>
- <Thing that sounds obvious but isn't MVP>

### Success Metrics
- <Primary metric — what proves this works>
- <Secondary metric>

### Constraints
- Budget: <range or appetite>
- Timeline: <hard dates or "as fast as quality allows">
- Regulatory: <relevant regulations>
- Technical: <any non-negotiable tech choices>

### Strategic Fit ({{STUDIO_NAME}} assessment)
- Vertical alignment: <which priority vertical>
- Reusable IP potential: <what patterns/modules transfer>
- Recommendation: ✅ Accept / 🔄 Reshape / ❌ Decline
- Reasoning: <1-2 sentences>
```

#### Round 3 (if needed): Negotiate Scope

If the client's appetite doesn't match their ambition (it rarely does), the Studio Director facilitates scope negotiation:

- "You've described 12 features but a 6-week timeline. Here's what I'd prioritise and why..."
- "Feature X is technically complex and risky. I'd suggest validating the concept first with a simpler version..."
- "This is actually two products. I'd recommend building Product A first, then extending to Product B."

#### Round 4 (if needed): Final Alignment

Client signs off on the Discovery Brief. This becomes the input to Phase 2 and the canonical handoff asset for the Delivery Orchestrator in Phase 4+.

### Go/No-Go Decision

The Studio Director applies the project intake filter (already defined in the agent prompt):

1. Does it deepen capability in a priority vertical?
2. Does it generate reusable IP?
3. Is the client willing to pay for quality?
4. Can it be shaped to a fixed appetite?
5. Does it fit current capacity?

If the answer is "decline," the Studio Director says so — with clear reasoning and (optionally) a suggestion for how to reshape the idea.

---

## Phase 2: Solution Design

**Who:** Solutions Architect
**Duration:** 1-3 conversation rounds with the client (technical stakeholders)
**Output:** SOLUTION-DESIGN.md

### What Happens

The Solutions Architect takes the approved Discovery Brief and designs the technical architecture. This is still conversational — the Architect asks clarifying questions and presents trade-offs for the client to decide.

### The Conversation Pattern

#### Round 1: Technical Discovery

**Architect asks:**
- What's the expected scale? (Users, data volume, request rate — even rough guesses)
- Any existing systems to integrate with? (Auth providers, payment gateways, third-party APIs)
- What's the deployment preference? (AWS, Vercel, on-prem, doesn't care)
- Any data residency requirements? (UK/EU, specific jurisdictions)
- Is offline capability needed?
- Real-time features? (Chat, live updates, notifications)

**Client provides:** Technical context, constraints, preferences.

**Architect produces:** First-pass architecture with explicit trade-offs:

```markdown
## Architecture Options

### Option A: <approach>
- Pros: ...
- Cons: ...
- Cost: ~£X/month at projected scale
- Timeline impact: +/- weeks

### Option B: <approach>
- Pros: ...
- Cons: ...
- Cost: ~£X/month
- Timeline impact: +/- weeks

### Recommendation: Option <X>
Reasoning: ...
```

#### Round 2: Validate Key Decisions

The Architect presents the 5-7 most consequential decisions and asks the client to confirm:

| # | Decision | Options | Recommendation | Client Decision |
|---|----------|---------|----------------|-----------------|
| 1 | Database | PostgreSQL vs MongoDB | PostgreSQL (relational data, joins) | ✅ / ❌ |
| 2 | Auth | NextAuth vs Clerk vs custom | NextAuth (cost, control) | ✅ / ❌ |
| 3 | Hosting | App Runner vs Elastic Beanstalk vs Vercel | App Runner (simplicity + Docker) | ✅ / ❌ |
| ... | ... | ... | ... | ... |

The client doesn't need to understand the technical details — they need to understand the trade-offs (cost, speed, risk) and make informed choices.

#### Round 3 (if needed): Resolve Open Questions

Any questions that surfaced during design that need client input (third-party API access, budget confirmation, compliance details).

### Output: SOLUTION-DESIGN.md

The full solution design document — same format the Architect already uses (defined in the agent prompt). This is committed to the project repo as `docs/SOLUTION-DESIGN.md`.

Key sections:
- Stack selection (with rationale)
- Data model (entity-relationship diagram or Prisma schema sketch)
- Infrastructure architecture (AWS resources, networking, deployment)
- API design (high-level endpoints/resolvers)
- Auth strategy
- Non-functional requirements (performance, security, accessibility)
- Cost estimate (monthly at projected scale)
- Risk register

---

## Phase 3: Product Breakdown

**Who:** Product Manager
**Duration:** 1-2 review rounds with the client
**Output:** PRD with prioritised user stories

### What Happens

The Product Manager takes the approved Discovery Brief + Solution Design and produces a PRD that breaks the product into buildable increments. This is the document the client signs off on — it defines *what* gets built, in what order, with what acceptance criteria.

### The PRD Structure

```markdown
# PRD: <Product Name>

## Overview
<Problem statement, target user, value proposition — distilled from Discovery Brief>

## User Personas
<2-3 personas with name, context, goals, pain points>

## Release Plan

### MVP (Phase 1) — Target: <date or "6 weeks">
<The smallest thing that validates the core hypothesis>

#### Epic 1: <Name>
- US-001: As a <persona>, I want <goal> so that <benefit>
  - AC: Given <context>, when <action>, then <result>
  - AC: Given <context>, when <action>, then <result>
- US-002: ...

#### Epic 2: <Name>
- US-003: ...

### v1.1 (Phase 2) — Target: <date or "after MVP validation">
<Features cut from MVP that add depth>

- US-010: ...
- US-011: ...

### v2.0 (Phase 3) — Future
<The vision features — only built if MVP validates>

- US-020: ...

## Prioritisation (MVP features only)

| Story | Reach | Impact | Confidence | Effort | RICE Score | Priority |
|-------|-------|--------|------------|--------|------------|----------|
| US-001 | ... | ... | ... | ... | ... | P1 |
| US-002 | ... | ... | ... | ... | ... | P1 |
| US-003 | ... | ... | ... | ... | ... | P2 |

## Success Metrics
<How we measure if the product is working — sourced from Discovery Brief>

## Out of Scope
<Explicit list — prevents scope creep during delivery>

## Open Questions
<Anything unresolved — needs client input>

## Dependencies
<Third-party APIs, external approvals, content, etc.>
```

### Client Review

The client reviews the PRD — specifically:
1. **Are the personas right?** (Does this match their mental model of the user?)
2. **Is the MVP scope right?** (Not too thin to be useful, not too thick to be slow)
3. **Are the priorities right?** (Would they sequence it differently?)
4. **Are the acceptance criteria testable?** (Would they know "done" when they see it?)

The client signs off on the PRD. From this point forward, the autonomous engine takes over.

---

## The Handoff: Intake → Delivery Orchestrator

Once the Discovery Brief is approved (and, for full intake, the Solution Design and PRD are in place), control passes from the Studio Director to the **Delivery Orchestrator**.

### The handoff phrase

The Studio Director confirms readiness: *"Discovery Brief is ready at `<path>`. Ready to hand off to the Delivery Orchestrator."*

{{USER_NAME}} then invokes the Delivery Orchestrator with one of:

```
Start Phase 4 scaffold for <slug>. Discovery Brief: <path>
```

```
Start Phase 5 feature delivery for <feature> on <project>.
Discovery Brief: <path>. PRD story: <story-id>.
```

The orchestrator's first action is to read the Discovery Brief. Everything else (Solution Design, PRD, DESIGN.md) is referenced from within it.

### Translating PRD stories into feature briefs

Each user story (or group of related stories) becomes a **feature brief** for the Delivery Orchestrator.

The Delivery Orchestrator selects the right mode:
- **Studio Mode** for complex stories (new data models, multi-component features, integration points)
- **Sprint Mode** for straightforward stories (CRUD, simple UI additions, bug fixes)

### Example: Translating PRD Stories to Feature Briefs

From the foodie platform PRD:

| User Story | Feature Brief | Expected Mode |
|-----------|---------------|---------------|
| US-001: User creates a taste profile through onboarding questionnaire | "Build the taste profile onboarding flow. 5-7 preference questions (cuisine types, spice tolerance, dietary restrictions) that generate an initial taste vector. See PRD US-001 and SOLUTION-DESIGN.md Section 4 (Data Model). Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md." | Studio |
| US-002: User sees a personalised feed of restaurants | "Build the personalised restaurant feed. Query restaurants ranked by taste vector similarity. Infinite scroll, category chips, distance filter. See PRD US-002. Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md." | Studio |
| US-003: User can save a restaurant to favourites | "Add save-to-favourites on restaurant cards. Toggle heart icon, persist to user profile, show in Saved tab. See PRD US-003. Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md." | Sprint |

The Delivery Orchestrator doesn't need the entire PRD in one prompt. Feed it one story (or one epic) at a time, plus the Discovery Brief path. The PRD and Solution Design live in the repo as reference docs — the exploring Architect and planning Tech Lead read them for context.

---

## Worked Example: The Foodie Platform

Here's how the full intake would play out for "a foodie social platform with user taste intelligence":

### Phase 1: Discovery

**Client says:** "I want a foodie social platform with user taste intelligence."

**Studio Director, Round 1:**
> Let me understand the vision. A few questions:
>
> 1. When you say "taste intelligence" — do you mean the platform learns what each user likes and recommends accordingly? Or something else?
> 2. Who's the target user? Young professionals discovering restaurants? Home cooks sharing recipes? Food critics reviewing?
> 3. What's the social element? Is this Instagram-for-food, Yelp-with-personality, or something different?
> 4. What exists today that your users are using instead? (Instagram food accounts, TikTok, Google Maps reviews, TripAdvisor?)
> 5. Is this a consumer app, a B2B tool for restaurants, or both?

**Client responds:** "It's for young foodies in London. The platform learns your taste — like Spotify does for music but for food. You rate dishes, not restaurants. Over time it gets smarter about what you'd like. The social bit is seeing what your friends rate highly. Think of it as a taste-matching engine with a social layer on top."

**Studio Director, Round 1 output:**

> **Understanding Check:**
>
> - **Core idea:** A dish-level rating platform that builds a personal taste profile and recommends new dishes/restaurants based on taste similarity — "Spotify for food."
> - **Target user:** Young professionals in London (25-35, eats out 2-3x/week, uses Instagram and Google Maps for food discovery today).
> - **Primary value:** Personalised dish recommendations powered by a taste vector (not restaurant-level reviews).
> - **Social layer:** See friends' ratings, discover through trusted taste (not influencers).
> - **Not:** A restaurant review platform (Yelp/TripAdvisor), a recipe sharing app, or a booking platform.
>
> Does that match your vision?

**Client confirms** with minor corrections.

**Studio Director, Round 2:**
> Now let's scope it. Questions:
>
> 1. MVP: if you could launch with 3 features only, which 3?
> 2. How do restaurants get onto the platform? User-generated? A seed database? Partnership?
> 3. What's your budget/appetite? Prototype to test the concept, or funded MVP to acquire users?
> 4. Revenue model? Freemium, restaurant partnerships, subscription?
> 5. Any hard deadlines?

**Client responds with answers...**

**Studio Director produces the Discovery Brief** (see template at `docs/intake/DISCOVERY-BRIEF-TEMPLATE.md`). Includes the go/no-go:

> **Strategic Fit:**
> - Vertical: Consumer social + AI personalisation — adjacent to {{STUDIO_NAME}}'s core but AI-native (aligns with brand pillar)
> - Reusable IP: Taste vector / recommendation engine is transferable to other personalisation use cases
> - Recommendation: ✅ Accept — the AI taste intelligence is genuinely differentiating. The social layer is a commodity; the personalisation engine is the moat.

### Phase 2: Solution Design

**Architect, Round 1:**
> I've read the Discovery Brief. Technical questions:
>
> 1. The taste vector — are we building a custom ML model, or can we start with a simpler approach (weighted tags, collaborative filtering)?
> 2. Restaurant/dish data source — Google Places API? Manual seeding? User-generated only?
> 3. Image-heavy? (Dish photos) If so, CDN + image processing pipeline needed.
> 4. Real-time features? (Live friend activity, push notifications for new recommendations)
> 5. Geographic scope — London only at launch?

**Conversation continues...** Architect presents stack options, client validates key decisions.

**Output:** `SOLUTION-DESIGN.md` committed to the repo.

### Phase 3: Product Breakdown

**Product Manager produces PRD** with 15-20 user stories across 3 releases:
- **MVP (8 stories):** Onboarding, dish rating, basic taste profile, restaurant browse, dish search, friend connections, feed, favourites
- **v1.1 (6 stories):** AI recommendations, taste similarity matching, photo uploads, restaurant detail page, push notifications, sharing
- **v2.0 (future):** Restaurant dashboard, group dining suggestions, taste-based event discovery

**Client reviews and signs off.**

### Phase 4+: Engine Takes Over

```
{{USER_NAME}} → Delivery Orchestrator:
  "Start Phase 4 scaffold for foodie-social — Next.js + NestJS + Prisma +
   Aurora Serverless. See docs/SOLUTION-DESIGN.md.
   Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md."
  → Sprint Mode

{{USER_NAME}} → Delivery Orchestrator:
  "Start Phase 5 feature delivery for taste-profile-onboarding on foodie-social.
   Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md. PRD story: US-001."
  → Studio Mode

{{USER_NAME}} → Delivery Orchestrator:
  "Build dish rating flow. See PRD US-002.
   Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md."
  → Studio Mode

{{USER_NAME}} → Delivery Orchestrator:
  "Add favourites. See PRD US-003.
   Discovery Brief: docs/intake/foodie-social/DISCOVERY-BRIEF.md."
  → Sprint Mode
... and so on, feature by feature. Every invocation passes the Discovery Brief
path so the orchestrator anchors on client intent per feature — even when
resuming on a different day or in a fresh session.
```

If mid-delivery the Orchestrator finds the strategic premise is wrong (target user mismatch, MVP scope needs revision, vertical fit weaker than expected), it **escalates back to the Studio Director** rather than absorbing the decision. The Studio Director revises the Discovery Brief and the orchestrator resumes.

---

## Summary: Where Humans and Machines Meet

| Phase | Who Leads | Client Involved? | Output | Conversational? |
|-------|-----------|-----------------|--------|-----------------|
| Discovery | **Studio Director** | Yes (2-4 rounds) | **Discovery Brief** | Yes — interview-style |
| Solution Design | Solutions Architect | Yes (1-3 rounds) | SOLUTION-DESIGN.md | Yes — trade-off discussions |
| Product Breakdown | Product Manager | Yes (1-2 rounds) | PRD | Yes — scope negotiation |
| Scaffold | **Delivery Orchestrator** | No | Project repo + infra | No — autonomous |
| Feature Delivery | **Delivery Orchestrator** | Approval gates only | Feature PRs | No — autonomous with checkpoints |

The handoff point is the **approved Discovery Brief** (with Solution Design and PRD in place for full intake). Everything before it is human-centric conversation. Everything after it is engine-driven delivery with human approval gates.

The Discovery Brief is the one document that travels the whole journey: produced in Phase 1, read in Phases 2 and 3 as reference, consumed as canonical input in Phase 4+, and revised by the Studio Director if delivery escalates a strategic concern.

---

## Appendix: When to Skip Phases

Not every product needs the full intake:

| Scenario | Start From | Discovery Brief |
|----------|-----------|-----------------|
| Brand new product, vague client idea | Phase 1 (Discovery) | Produced in Phase 1 |
| Client has a clear brief but no architecture | Phase 2 (Solution Design) | Produce a short Discovery Brief first (one conversation round), then go to Phase 2 |
| Architecture exists, need to scope features | Phase 3 (Product Breakdown) | Produce a short Discovery Brief first if none exists |
| Brand-new project scaffold (Phase 4) | Phase 4 (Scaffold) | **Required.** A new project cannot be scaffolded blind — if no brief exists, pause and run Phase 1 first |
| Feature delivery on an existing project (Phase 5) | Phase 5 (Feature Brief → Delivery Orchestrator) | **Use if present.** Check `docs/intake/<slug>/DISCOVERY-BRIEF.md`. If absent on a legacy project, the orchestrator proceeds and records `discoveryBrief: null` in state with an explicit note. {{USER_NAME}} may backfill a brief at any time. |

**The asymmetry matters.** Phase 4 (scaffold) and Phase 5 (feature) look similar to an operator — both invoke the Delivery Orchestrator — but they have different Discovery Brief requirements:

- **Phase 4 is origin.** A project has no prior strategic context. Scaffolding without a brief is working blind. Route to Studio Director for Phase 1 first.
- **Phase 5 is continuation.** The project has prior context (code, DESIGN.md, retrospectives). A brief would sharpen focus but is not a prerequisite — legacy projects (Fleet Log, NewsPulse) predate this policy and their feature work continues without backfill ceremony.

Fleet Log started at Phase 2 ({{USER_NAME}} was the client and already knew what he wanted). The foodie platform starts at Phase 1. NewsPulse article search started at Phase 5 (existing project, feature-level work).

**Rule of thumb:** even when skipping Phase 1, if a project is worth building it's worth having a one-page Discovery Brief as its strategic anchor. A 20-minute write-up saves hours of re-derived context later.
