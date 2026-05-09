# Claude Code Skills Directory

This directory is symlinked to `~/.claude/skills/` via `scripts/install.sh`. Claude Code automatically discovers and loads skills from this location.

## How Skills Work

Skills are structured Markdown files (`SKILL.md`) with YAML frontmatter that Claude Code scans at startup. It reads only the `name` and `description` (~100 tokens per skill). When a task matches a skill's description, the full instructions are loaded into context — *automatically*, without explicit invocation.

## Skills vs Commands vs Rules

| Mechanism | Location | Invocation | Purpose |
|-----------|----------|------------|---------|
| **Skills** | `.claude/skills/<name>/SKILL.md` | *Auto-detected* by task context | Encoded methodology — "always do X when Y" |
| **Commands** | `.claude/commands/<cat>/<name>.md` | Explicit: `/category:command` | On-demand workflows — "do X now" |
| **Rules** | `.claude/rules/<name>.md` | *Auto-loaded* by file type | Coding standards — "when editing .ts files, follow these rules" |

Think of it this way:
- *Rules* = what the code should look like (per file type)
- *Skills* = how to approach categories of work (per task context)
- *Commands* = specific procedures to run on demand

## Installed Skills

| Skill | Auto-triggers on | Purpose |
|-------|-----------------|---------|
| `security-first` | Auth, input handling, API endpoints, secrets | Secure coding patterns (OWASP, injection prevention, JWT, CORS) |
| `nextjs-patterns` | App Router pages, components, server actions | Next.js 15+ best practices (RSC, data fetching, forms, metadata) |
| `prisma-patterns` | Schema edits, queries, migrations, seed data | Prisma ORM patterns (indexes, pagination, connection pooling, error mapping) |
| `testing-standards` | Test files, feature implementation, bug fixes | Testing methodology (behaviour-driven, mocking strategy, coverage, RTL) |
| `terraform-aws` | .tf files, AWS resources, infrastructure design | Terraform + AWS patterns (modules, IAM, state, cost control) |
| `api-design-patterns` | API routes, resolvers, service interfaces | API standards (envelope pattern, validation, pagination, error codes) |
| `accessibility-standards` | UI components, forms, modals, navigation | WCAG 2.2 AA (semantic HTML, keyboard, ARIA, contrast, motion) |
| `git-workflow` | Branch creation, commits, PRs, merge conflicts | Trunk-based dev, conventional commits, targeted git add |
| `error-handling` | try/catch, validation, service boundaries | Structured error handling (domain errors, Prisma mapping, Server Actions) |
| `performance-awareness` | DB queries, React components, API handlers | Anti-pattern detection (N+1, unbounded queries, missing Suspense, bundle bloat) |

## Adding a New Skill

1. Create a directory: `.claude/skills/<skill-name>/` (from the repo root)
2. Add a `SKILL.md` with YAML frontmatter (`name`, `description`) and Markdown instructions
3. The `name` field must match the folder name (e.g., folder `security-first` → `name: security-first`)
4. Optionally add supporting files: `scripts/`, `templates/`, `examples/`
5. Commit and push — the symlink ensures it's immediately available

### SKILL.md Template

```markdown
---
name: Descriptive Skill Name
description: One-line description of when Claude should use this skill. Be specific about trigger contexts.
---

# Skill Name

When [trigger context], automatically apply these patterns.

## Section 1
...

## Section 2
...
```

## Symlink Setup

The install script creates: `~/.claude/skills/ → <repo>/.claude/skills/`

If the symlink doesn't exist, re-run:

```bash
bash scripts/install.sh
```
