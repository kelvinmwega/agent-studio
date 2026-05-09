---
name: prisma-patterns
description: Automatically applies Prisma ORM best practices when writing database schemas, queries, migrations, or seed data. Triggers on Prisma schema edits, migration generation, findMany/findFirst/create/update/delete calls, and connection pool configuration.
---

# Prisma & Database Patterns

When working with Prisma ORM and PostgreSQL/MongoDB, automatically apply these patterns.

## Schema Design

- Use `@id @default(cuid())` for primary keys (not autoincrement — portable, non-guessable)
- Always add `createdAt DateTime @default(now())` and `updatedAt DateTime @updatedAt` to every model
- Use `@unique` for natural keys (email, slug, etc.)
- Define indexes on columns used in WHERE, ORDER BY, and JOIN clauses:
  ```prisma
  @@index([customerId, createdAt(sort: Desc)])
  ```
- Use enums for finite value sets — don't store magic strings
- Soft delete with `deletedAt DateTime?` instead of hard delete where business requires audit trail
- Add `@@map("snake_case_table_name")` and `@map("snake_case_column")` for PostgreSQL naming conventions

## Queries

- Always use `select` or `include` — never fetch all columns:
  ```typescript
  // Good — only fetch what you need
  const user = await prisma.user.findUnique({
    where: { id },
    select: { id: true, name: true, email: true },
  });

  // Bad — fetches everything including passwordHash
  const user = await prisma.user.findUnique({ where: { id } });
  ```
- Use `findUnique` over `findFirst` when querying by unique field
- Paginate with cursor-based pagination for large datasets:
  ```typescript
  const items = await prisma.item.findMany({
    take: limit,
    skip: cursor ? 1 : 0,
    cursor: cursor ? { id: cursor } : undefined,
    orderBy: { createdAt: 'desc' },
  });
  ```
- Use transactions for multi-step mutations:
  ```typescript
  await prisma.$transaction([
    prisma.order.create({ data: orderData }),
    prisma.inventory.update({ where: { id: itemId }, data: { stock: { decrement: 1 } } }),
  ]);
  ```

## Migrations

- Always use `npx prisma migrate dev --name descriptive_name --create-only` first to review SQL
- Never add a required column without a default value or backfill strategy
- Never drop columns in the same migration that adds the replacement
- For large tables: use batched data migration scripts, not single UPDATE statements
- Keep the migration lock file (`migration_lock.toml`) committed
- In production Docker: `prisma migrate deploy` in entrypoint, not `prisma migrate dev`

## Connection Pooling

- Lambda / serverless: use `connection_limit=1` + `pgbouncer=true` (or Prisma Accelerate)
- Elastic Beanstalk / containers: `connection_limit=10` (adjust based on instance count)
- Never leave connection limit at default in production — it will exhaust the pool
- For RDS: be aware of SSL requirements — use `sslmode=require` or pin the RDS CA bundle

## Seed Data

- Seed file: `prisma/seed.ts` with `tsx` as runner
- Use `upsert` in seeds (idempotent — safe to re-run):
  ```typescript
  await prisma.serviceType.upsert({
    where: { name: 'Oil Change' },
    update: {},
    create: { name: 'Oil Change', description: '...' },
  });
  ```
- Include realistic sample data — not "test1", "test2"

## Validation

- Always validate input with Zod before passing to Prisma
- Infer types from Zod schemas, not Prisma client types (single source of truth)
- Validate IDs: `z.string().cuid()` for CUID PKs, `z.string().uuid()` for UUID PKs
- Transform dates: `z.coerce.date()` for string-to-Date conversion

## Error Handling

- Catch `PrismaClientKnownRequestError` for constraint violations:
  - `P2002`: Unique constraint violation → "Already exists"
  - `P2025`: Record not found → 404
  - `P2003`: Foreign key violation → "Related record not found"
- Never expose raw Prisma errors to clients — map to API envelope errors
