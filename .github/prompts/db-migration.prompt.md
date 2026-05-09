---
agent: senior-backend-engineer
description: Plan and generate a safe database migration with rollback strategy
---

Plan a database migration for the described schema change. Analyse the current Prisma schema, assess data impact (nullable vs required, backfill needed?), application impact (which files use affected models?), and downtime risk. Generate the migration with `--create-only`, review the SQL for destructive operations, provide a rollback script, validation queries, and list all application files that need updating (queries, validators, DTOs, frontend forms, seed data).
