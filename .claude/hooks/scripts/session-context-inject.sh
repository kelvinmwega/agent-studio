#!/usr/bin/env bash
# Hook: session-context-inject.sh
# Event:   SessionStart
# Matcher: (none — fires on every session start)
# Purpose: Inject a brief context reminder into the session so Claude always has
#          stack conventions front-of-mind, even after compaction.

cat <<'EOF'
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 📋 Project Context — dev-agents team conventions
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Tech stack:
  Frontend  : Next.js 15+ App Router, Tailwind CSS v4, shadcn/ui, Radix UI
  Backend   : NestJS 11, GraphQL (Apollo, code-first), Prisma ORM
  Databases : PostgreSQL (Aurora Serverless v2), MongoDB
  Cloud     : AWS (Lambda, S3, CloudFront, App Runner, EB, ECR, API GW, Aurora,
               Route 53, ACM, CloudWatch)
  Infra     : Terraform, Docker, GitHub Actions
  Auth      : NextAuth, Google OAuth, JWT
  Testing   : Vitest, React Testing Library, Jest

Hard rules (non-negotiable):
  ✅  British English in all copy, comments, and documentation
  ✅  Strict TypeScript — no `any`, no `as` casts without comment justification
  ✅  API responses use { data, error, meta } envelope — no naked objects
  ✅  Zod validation on all user / external inputs
  ✅  Conventional commits: type(scope): imperative description (no full stop)
  ✅  No console.log in production code — use structured logger or remove
  ✅  No secrets or credentials in source code or diffs
  ✅  Trunk-based development — short-lived branches, PRs to main

Read CLAUDE.md and .claude/rules/*.md for full details.
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF
