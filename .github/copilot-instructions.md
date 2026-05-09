# Copilot Instructions

These instructions apply to **all** GitHub Copilot interactions in this workspace — completions, inline chat, and chat panel.

## Language

Use **British English** in all generated text: comments, documentation, error messages, variable names where English words appear (e.g., `colour`, `behaviour`, `initialise`, `organisation`).

## TypeScript

- **Strict mode** — assume `strict: true` in all TypeScript configs
- **No `any`** — use `unknown`, generics, or `satisfies` instead
- **No `enum`** — use `as const` objects or union types
- **No `as` assertions** without a preceding runtime type guard
- **Prefer `interface`** for object shapes, `type` for unions/intersections
- **Explicit return types** on exported functions
- **No default exports** except Next.js pages/layouts

## Full Stack Context

This workspace spans:

- **Frontend:** Next.js 15+ (App Router, RSC, ISR/SSG/CSR), Tailwind CSS v4, shadcn/ui, Radix UI, Base UI
- **Backend:** NestJS, GraphQL (Apollo, code-first), Prisma ORM
- **Databases:** PostgreSQL (Aurora Serverless v2), MongoDB
- **Auth:** NextAuth, Google OAuth, JWT
- **Testing:** Vitest, React Testing Library, Jest
- **Cloud:** AWS (Lambda, S3, CloudFront, App Runner, ECR, API Gateway, Aurora, Route 53, ACM, CloudWatch)
- **Infra:** Terraform, Docker, GitHub Actions

## API Envelope Pattern

All API responses follow this shape:

```typescript
interface ApiResponse<T> {
  data: T | null
  error: { code: string; message: string; details?: unknown } | null
  meta?: { page?: number; limit?: number; total?: number; cursor?: string }
}
```

When generating API handlers, resolvers, or client fetch utilities, always use this pattern.

## Conventional Commits

When generating commit messages, follow [Conventional Commits](https://www.conventionalcommits.org/):

```
type(scope): description
```

Types: `feat`, `fix`, `chore`, `docs`, `test`, `refactor`, `perf`, `ci`, `build`

## Code Style

- Functional React components only
- Named exports (no default exports except Next.js pages/layouts)
- Co-locate tests: `feature.ts` → `feature.test.ts`
- Path aliases (`@/`) over deep relative imports
- No `console.log` in production code — use structured logging
- No commented-out code

## Agents

For specialised assistance, switch to a dedicated agent in Copilot Chat:

- **Studio Director** — project intake, vertical strategy, portfolio positioning, go-to-market
- **Solutions Architect** — pre-sales scoping, solution design, effort estimation, compliance mapping
- **Product Manager** — PRDs, user stories, feature specs, acceptance criteria
- **Tech Lead** — architecture, PR reviews, system design, tech debt
- **Senior Frontend Engineer** — Next.js, React, UI components, client state
- **Senior Backend Engineer** — NestJS, GraphQL, Prisma, APIs, auth
- **Senior DevOps Engineer** — Terraform, AWS, Docker, CI/CD, monitoring
- **Fullstack MERN Engineer** — full-slice features across MongoDB → Lambda → shared-types → Next.js
