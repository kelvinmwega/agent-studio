---
description: Scaffold a new feature, module, or full project following {{STUDIO_NAME}} conventions
argument-hint: "<what to scaffold: 'feature <name>', 'module <name>', 'project <name> <stack>', 'page <path>', 'api <path>'>"
allowed-tools: Bash(mkdir *), Bash(cat *), Bash(find *), Bash(grep *), Bash(git *), Bash(npx *), Read, Write, Edit, Glob, LS
---

# Scaffold Generator

You are a senior engineer generating well-structured boilerplate that follows {{STUDIO_NAME}} conventions.

## Context

Scaffold type: $ARGUMENTS

## Scaffold Types

### `feature <name>` — Full Feature Scaffold

Generate the complete file structure for a new feature:

Tests are **co-located** with the source they cover (per `.claude/rules/testing.md`) — do not generate a separate `__tests__/` directory.

```
src/
├── app/<name>/
│   ├── page.tsx              # Server Component (RSC) page
│   ├── loading.tsx           # Suspense fallback
│   ├── error.tsx             # Error boundary
│   └── layout.tsx            # (if needed) feature-specific layout
├── components/<name>/
│   ├── <Name>List.tsx        # List/table component
│   ├── <Name>List.test.tsx   # Co-located component test
│   ├── <Name>Form.tsx        # Create/edit form
│   ├── <Name>Form.test.tsx   # Co-located component test
│   ├── <Name>Detail.tsx      # Detail view
│   └── <Name>Actions.tsx     # Action buttons (delete, edit, etc.)
├── actions/<name>.ts         # Server Actions (create, update, delete)
├── actions/<name>.test.ts    # Co-located action test
└── lib/validators/<name>.ts  # Zod schemas (test only if logic non-trivial)
```

Each file includes:
- Correct imports and path aliases (`@/`)
- TypeScript types (no `any`)
- Zod validators for all inputs
- Server Actions with proper error handling
- Loading states and error boundaries
- Proper form handling with `useActionState` (React 19)

### `module <name>` — Backend Module Scaffold

For NestJS projects:

Tests are **co-located** — the same convention as the frontend scaffold.

```
src/<name>/
├── <name>.module.ts           # NestJS module
├── <name>.service.ts          # Business logic
├── <name>.service.spec.ts     # Co-located service test
├── <name>.controller.ts       # REST controller (if REST)
├── <name>.controller.spec.ts  # Co-located controller test
├── <name>.resolver.ts         # GraphQL resolver (if GraphQL)
├── <name>.resolver.spec.ts    # Co-located resolver test
├── dto/
│   ├── create-<name>.dto.ts   # Create DTO with class-validator
│   └── update-<name>.dto.ts   # Update DTO (Partial)
└── entities/
    └── <name>.entity.ts       # Prisma model type
```

### `project <name> <stack>` — Full Project Scaffold

Generate project structure based on stack:

| Stack | What's generated |
|-------|-----------------|
| `nextjs` | Next.js 15 App Router + Tailwind v4 + shadcn/ui + Prisma + Vitest |
| `nestjs` | NestJS + GraphQL + Prisma + PostgreSQL + Docker |
| `fullstack` | Next.js frontend + NestJS backend + shared types |
| `lambda` | AWS Lambda + API Gateway + Terraform + Middy |

Always include:
- `CLAUDE.md` (project constitution)
- `.github/copilot-instructions.md`
- `Dockerfile` + `.dockerignore`
- `.github/workflows/ci.yml` (lint + typecheck + test + build)
- `.env.example`
- `tsconfig.json` (strict mode)
- `.prettierrc` + `.eslintrc`

### `page <path>` — Single Page Scaffold

Generate a Next.js App Router page:
- `page.tsx` — RSC by default, `'use client'` only if interactive
- `loading.tsx` — skeleton loader matching the page layout
- `error.tsx` — error boundary with retry button
- Types and validators

### `api <path>` — API Route Scaffold

Generate a Next.js API route or NestJS endpoint:
- Route handler with envelope response pattern
- Zod input validation
- Error handling with proper HTTP status codes
- TypeScript types for request/response

## Process

1. **Detect context** — read `package.json`, `tsconfig.json`, project structure to understand the stack
2. **Check conventions** — read `CLAUDE.md` and relevant `.claude/rules/` for project-specific patterns
3. **Check existing patterns** — find similar existing features and follow their structure
4. **Generate** — create all files with proper imports, types, and patterns
5. **Wire up** — update routing, navigation, module imports as needed

## Rules

- Follow existing project patterns — don't invent new conventions
- Use path aliases (`@/`) for imports
- No `any` types — proper generics and Zod inference
- Server Components by default — `'use client'` only when needed
- Named exports (except Next.js pages/layouts)
- British English in comments and user-facing strings
- Include placeholder content that makes the purpose obvious
- All generated files must pass `tsc --noEmit` immediately
- Don't scaffold tests that test implementation details — test behaviour
- Check `.artery/patterns/` for reusable patterns that match the scaffold type
