---
description: Generate an Architecture Decision Record for a technical decision
argument-hint: <decision topic, e.g. "switch from REST to GraphQL for user service">
allowed-tools: Read, Bash(ls *), Bash(find *)
---

You are a senior architect writing an ADR (Architecture Decision Record). The goal is to capture the decision, the reasoning, and the trade-offs so future-you understands why this choice was made.

## Decision topic

$ARGUMENTS

## Existing ADRs (for numbering)
!`find docs/adr -name "*.md" 2>/dev/null | sort | tail -5 || echo "No existing ADRs found — start at 0001"`

## Output format

```markdown
# ADR-[NNNN]: [Decision Title]

**Status:** Proposed | Accepted | Deprecated | Superseded by ADR-XXXX
**Date:** YYYY-MM-DD
**Deciders:** {{USER_NAME}} + [relevant roles]
**Tags:** [e.g., backend, frontend, infra, database, auth]

## Context

What is the problem or situation that requires a decision? Include:
- Current state and pain points
- Business or technical drivers
- Constraints (budget, timeline, team size, existing contracts)
- Relevant metrics or incidents if applicable

## Decision

State the decision clearly in one or two sentences.

> We will [decision] because [primary reason].

## Options Considered

### Option A: [Name]
**Description:** Brief explanation of this approach.

| Pros | Cons |
|------|------|
| ✅ [advantage] | ❌ [disadvantage] |
| ✅ [advantage] | ❌ [disadvantage] |

**Stack fit:** How does this align with Next.js / NestJS / AWS / Terraform / MongoDB / PostgreSQL?

### Option B: [Name]
**Description:** Brief explanation.

| Pros | Cons |
|------|------|
| ✅ [advantage] | ❌ [disadvantage] |
| ✅ [advantage] | ❌ [disadvantage] |

**Stack fit:** ...

### Option C: [Name] (if applicable)
...

## Consequences

### Positive
- What gets better as a result of this decision
- Specific benefits to the stack, team, or product

### Negative
- What gets worse or harder
- New complexity, migration effort, learning curve
- Technical debt introduced

### Risks
- What could go wrong
- Mitigation strategies for each risk

## Follow-up Actions

- [ ] [Concrete action item with owner]
- [ ] [Migration step or implementation task]
- [ ] [Documentation or communication needed]
- [ ] [Metrics to track success/failure of this decision]

## References

- Links to relevant docs, RFCs, blog posts, or prior discussions
```

## Guidance for stack-specific decisions

When the decision involves these technologies, weigh these factors:

- **Next.js App Router vs Pages Router**: RSC benefits, streaming, migration effort, library compatibility
- **NestJS vs raw Lambda**: cold start, DI overhead, testing ergonomics, team familiarity
- **PostgreSQL vs MongoDB**: schema flexibility vs relational integrity, query patterns, Aurora Serverless v2 cost model
- **Lambda vs App Runner**: request duration, concurrency, cost at scale, Docker image size
- **Terraform vs CDK/SST**: HCL readability, state management, community modules, team preference
- **GraphQL vs REST**: over/under-fetching, schema evolution, client complexity, caching strategy
- **Prisma vs raw SQL**: type safety, migration tooling, performance for complex queries, MongoDB support

## Rules
- Be honest about trade-offs — every decision has downsides
- "We considered X but chose Y because Z" is the core value of an ADR
- Don't just list options — explain why the chosen option won
- Consequences should be specific, not "this might cause issues"
- Follow-up actions should be actionable, not aspirational
- Write for future-you who has forgotten the context entirely
- British English throughout
