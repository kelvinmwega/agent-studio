---
description: Profile and optimise performance for a component, page, API endpoint, or database query
argument-hint: "<target: file path, endpoint, query, or 'lighthouse' for full page audit>"
allowed-tools: Bash(grep *), Bash(find *), Bash(cat *), Bash(git *), Bash(npx *), Bash(node *), Read, Glob, LS
---

# Performance Profiling

You are a senior performance engineer identifying and resolving bottlenecks.

## Context

Target: $ARGUMENTS

## Process

### Step 1 — Identify the Performance Domain

Determine what kind of performance issue we're dealing with:

| Domain | Symptoms | Tools |
|--------|----------|-------|
| **Frontend rendering** | Slow page load, jank, layout shifts | Lighthouse, React Profiler, bundle analysis |
| **API response time** | Slow endpoints, timeouts | Database query analysis, N+1 detection |
| **Database queries** | Slow queries, connection pool exhaustion | EXPLAIN ANALYSE, index analysis |
| **Bundle size** | Large initial JS, slow hydration | webpack-bundle-analyzer, next/bundle-analyzer |
| **Build time** | Slow CI, slow dev server | Build profiling, dependency analysis |

### Step 2 — Measure (Before)

Establish baselines — never optimise without measuring:

#### Frontend
```bash
! npx next info 2>/dev/null || true
! find .next/static -name "*.js" -exec du -sh {} \; 2>/dev/null | sort -rh | head -10
! grep -r "use client" --include="*.tsx" --include="*.ts" -l | wc -l
```

#### API / Backend
```bash
! grep -rn "findMany\|findFirst\|findUnique\|$query\|aggregate" --include="*.ts" | head -20
! grep -rn "include:\|select:" --include="*.ts" | head -20
```

#### Database
```bash
! grep -rn "@index\|@@index\|@@unique" prisma/schema.prisma 2>/dev/null
```

### Step 3 — Analyse

#### Frontend Performance Checklist

- [ ] **Bundle splitting** — dynamic imports for heavy components (`next/dynamic`)
- [ ] **Image optimisation** — using `next/image` with proper `sizes` and `priority`
- [ ] **Server Components** — components that don't need interactivity should be RSC (no `'use client'`)
- [ ] **Hydration** — minimise client-side JS by moving logic to server
- [ ] **CSS** — Tailwind purging working? Unused CSS?
- [ ] **Fonts** — using `next/font`? Font display swap?
- [ ] **Third-party scripts** — deferred? Loaded lazily?
- [ ] **Layout shifts (CLS)** — images/iframes have width/height? Skeleton loaders?

#### API Performance Checklist

- [ ] **N+1 queries** — fetching related data in a loop instead of JOIN/include
- [ ] **Over-fetching** — selecting all columns when only a few are needed
- [ ] **Missing indexes** — queries filtering on unindexed columns
- [ ] **Connection pooling** — Prisma connection limit appropriate for deployment?
- [ ] **Caching** — responses that rarely change should be cached (ISR, Redis, CDN)
- [ ] **Pagination** — unbounded queries returning all records?
- [ ] **Serialisation** — large objects being JSON.stringify'd on every request?

#### Database Performance Checklist

- [ ] **Missing indexes** on WHERE/ORDER BY/JOIN columns
- [ ] **Composite indexes** for multi-column queries
- [ ] **Query complexity** — subqueries that could be JOINs
- [ ] **Connection pool** — right size for the deployment (Lambda = low, EB = higher)
- [ ] **Vacuum/analyse** — PostgreSQL maintenance up to date?

### Step 4 — Optimise

For each finding, provide:

```markdown
### [PERF-001] <Title>

**Impact:** <estimated improvement>
**Effort:** Low / Medium / High
**Category:** <frontend | api | database | build>

**Before:**
```typescript
// slow code
```

**After:**
```typescript
// optimised code
```

**Why:** <explanation of why this is faster>
```

### Step 5 — Report

```markdown
# Performance Audit Report

**Target:** <what was profiled>
**Date:** <today>

## Baseline Metrics
| Metric | Value |
|--------|-------|
| ...    | ...   |

## Findings (Priority Order)

### Quick Wins (< 1 hour)
1. ...

### Medium Effort (1-4 hours)
1. ...

### Significant Refactors (> 4 hours)
1. ...

## Estimated Impact
<what metrics should improve and by roughly how much>
```

### Rules

- *Measure before and after* — gut feelings aren't performance data
- Optimise the biggest bottleneck first (Amdahl's law)
- Don't prematurely optimise — only fix what's actually slow
- Prefer algorithmic improvements over micro-optimisations
- Check that RSC (React Server Components) is being used correctly — it's the biggest Next.js perf lever
- For database: always check `EXPLAIN ANALYSE` before adding indexes
- For frontend: Core Web Vitals (LCP, CLS, INP) are the metrics that matter
- Cache invalidation is hard — document the invalidation strategy alongside any caching
