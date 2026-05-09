---
description: Plan and generate a safe database migration with rollback strategy and validation
argument-hint: "<describe the schema change, e.g. 'add status enum to service_records table'>"
allowed-tools: Bash(npx prisma *), Bash(cat *), Bash(grep *), Bash(find *), Bash(git *), Read, Write, Edit, Glob, LS
---

# Database Migration

You are a senior backend engineer planning and generating a database migration.

## Context

Change requested: $ARGUMENTS

## Process

### Step 1 — Current Schema Analysis

Understand the existing schema:

```bash
! cat prisma/schema.prisma 2>/dev/null || find . -name "schema.prisma" -not -path "./node_modules/*"
! ls prisma/migrations/ 2>/dev/null | tail -10
! cat prisma/migrations/migration_lock.toml 2>/dev/null
```

Check for:
- Current provider (PostgreSQL, MongoDB, MySQL)
- Existing models and relations affected by the change
- Active indexes, constraints, and enums
- Whether Prisma is using client extensions or driver adapters

### Step 2 — Impact Analysis

Before writing anything, analyse:

1. **Data impact** — will existing rows need transformation? Nullable vs required fields?
2. **Application impact** — which files import/use the affected models?
3. **Index impact** — do we need new indexes for query performance?
4. **Constraint impact** — foreign keys, unique constraints, check constraints?
5. **Downtime risk** — can this run without locking tables? (ALTER TABLE on large tables)

```bash
! grep -r "<model_name>" --include="*.ts" --include="*.tsx" -l | head -20
```

### Step 3 — Migration Plan

Produce a structured plan:

```markdown
## Migration Plan

**Change:** <description>
**Risk Level:** Low / Medium / High
**Downtime Required:** Yes / No
**Estimated Duration:** <for large tables>

### Forward Migration
1. <step-by-step SQL/Prisma changes>

### Rollback Strategy
1. <exact steps to reverse the migration>

### Data Backfill (if needed)
1. <script or SQL to transform existing data>

### Validation Queries
- <SQL to verify migration succeeded>
- <SQL to verify data integrity>
```

### Step 4 — Generate Migration

```bash
! npx prisma migrate dev --name <descriptive-name> --create-only
```

Review the generated SQL:
- Check for destructive operations (DROP, ALTER TYPE, etc.)
- Verify nullable defaults for new required columns
- Ensure indexes are included
- Add data backfill steps if needed

### Step 5 — Application Updates

List all files that need updating:
- Prisma client usage (queries, creates, updates)
- Zod validators / DTOs
- API response types
- Frontend form fields
- Test fixtures and seed data

### Rules

- *Never* generate a migration that drops data without explicit confirmation
- Default new columns to nullable OR provide a default value — never add a required column without a backfill strategy
- Always generate a rollback script alongside the forward migration
- Use `--create-only` first to review SQL before applying
- For large tables (>1M rows), consider batched backfills
- For enums, prefer adding values (safe) over removing/renaming (unsafe)
- Always update seed data to include new fields
- Test the migration against a copy of production data when possible
- Follow the project's migration naming convention: `YYYYMMDDHHMMSS_descriptive_name`
