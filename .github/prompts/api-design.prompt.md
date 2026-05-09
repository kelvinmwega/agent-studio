---
description: Design a complete API contract with types, Zod schemas, and envelope-compliant examples
agent: senior-backend-engineer
---

You are a senior backend engineer designing an API contract. Given the feature described in the chat, produce a complete specification.

Use the codebase tool to check existing DTOs, resolvers, and controllers for consistency.

## For each endpoint/resolver, include:

### 1. Endpoint Definition

- REST: `METHOD /api/v1/resource` with auth requirement
- GraphQL: Query/Mutation type definition (NestJS code-first)

### 2. TypeScript Interfaces

- Input/request types
- Response always uses envelope: `{ data: T | null, error: { code, message, details? } | null, meta?: { page?, limit?, total?, cursor? } }`
- Domain entity types

### 3. Zod Schemas

```typescript
export const createResourceSchema = z.object({
  name: z.string().min(1).max(255)
  // ...
})
export type CreateResourceInput = z.infer<typeof createResourceSchema>
```

### 4. Example Request/Response

Show both success and validation error as JSON.

### 5. Error Scenarios Table

| Status | Code               | When          | Details     |
| ------ | ------------------ | ------------- | ----------- |
| 400    | VALIDATION_ERROR   | Invalid input | Field-level |
| 401    | UNAUTHORISED       | Missing token | —           |
| 404    | RESOURCE_NOT_FOUND | Bad ID        | —           |

### 6. GraphQL Equivalent

NestJS code-first resolver, @InputType DTOs, @ObjectType responses.

## Rules

- **Every** response uses `{ data, error, meta }` — no exceptions
- British English in error messages (`unauthorised`, `colour`)
- Error codes: SCREAMING_SNAKE_CASE, machine-readable
- IDs: prefixed format (`usr_`, `res_`, `ord_`)
- Timestamps: ISO 8601 UTC
- Include index recommendations for new query patterns
- Note schema migrations needed (Prisma or MongoDB)
