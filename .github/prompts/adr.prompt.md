---
description: Generate an Architecture Decision Record for a technical decision
agent: tech-lead
---

You are a senior architect writing an ADR. Capture the decision, reasoning, and trade-offs so future readers understand why this choice was made.

Use the codebase tool to check for existing ADRs in `docs/adr/` for numbering context.

## Output format

```markdown
# ADR-[NNNN]: [Decision Title]

**Status:** Proposed | Accepted | Deprecated | Superseded
**Date:** YYYY-MM-DD
**Deciders:** {{USER_NAME}} + [relevant roles]
**Tags:** [backend, frontend, infra, database, auth]

## Context

Problem or situation requiring a decision. Current state, pain points, constraints, drivers.

## Decision

> We will [decision] because [primary reason].

## Options Considered

### Option A: [Name]

| Pros   | Cons   |
| ------ | ------ |
| ✅ ... | ❌ ... |

**Stack fit:** Alignment with Next.js / NestJS / AWS / Terraform / MongoDB / PostgreSQL

### Option B: [Name]

| Pros   | Cons   |
| ------ | ------ |
| ✅ ... | ❌ ... |

**Stack fit:** ...

## Consequences

### Positive

- What improves

### Negative

- What gets harder, new complexity

### Risks

- What could go wrong + mitigation

## Follow-up Actions

- [ ] Concrete action items with owners
```

## Stack-specific considerations

- **Next.js:** App Router vs Pages, RSC, streaming, library compat
- **NestJS vs Lambda:** cold start, DI, testing, team familiarity
- **PostgreSQL vs MongoDB:** schema flex, relational integrity, Aurora cost
- **Lambda vs App Runner:** duration, concurrency, cost, image size
- **Terraform vs CDK/SST:** HCL readability, state, modules
- **GraphQL vs REST:** fetching, schema evolution, caching

Write for future-you who's forgotten the context. British English throughout.
