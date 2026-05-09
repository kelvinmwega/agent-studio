---
name: api-design-patterns
description: Automatically applies API design standards when creating endpoints, resolvers, route handlers, or service interfaces. Triggers on API route creation, GraphQL resolver writing, REST endpoint implementation, and request/response type definitions.
---

# API Design Patterns

When designing or implementing APIs (REST, GraphQL, Server Actions), automatically apply these patterns.

## Response Envelope

Every API response follows the envelope pattern — no exceptions:

```typescript
interface ApiResponse<T> {
  data: T | null;
  error: { code: string; message: string; details?: unknown } | null;
  meta?: { page?: number; limit?: number; total?: number; cursor?: string };
}
```

- Success: `{ data: T, error: null }`
- Failure: `{ data: null, error: { code, message } }`
- Paginated: include `meta` with pagination info
- Never return raw data without the envelope wrapper

## Error Handling

- Use specific error codes, not generic ones:
  ```typescript
  // Good
  { code: 'CUSTOMER_NOT_FOUND', message: 'Customer with ID xyz does not exist' }
  { code: 'EMAIL_ALREADY_EXISTS', message: 'A customer with this email already exists' }

  // Bad
  { code: 'NOT_FOUND', message: 'Not found' }
  { code: 'ERROR', message: 'Something went wrong' }
  ```
- Map HTTP status codes correctly:
  - `400` — validation error (bad input)
  - `401` — not authenticated
  - `403` — not authorised (authenticated but insufficient permissions)
  - `404` — resource not found
  - `409` — conflict (duplicate, concurrent modification)
  - `422` — unprocessable entity (valid syntax but semantically wrong)
  - `429` — rate limited
  - `500` — internal server error (never expose details)
- Never expose stack traces, SQL queries, or internal paths in error responses

## Input Validation

- Validate with Zod at the API boundary — before any business logic:
  ```typescript
  const CreateCustomerSchema = z.object({
    name: z.string().trim().min(1).max(255),
    email: z.string().email().toLowerCase(),
    phone: z.string().optional(),
  });
  ```
- Transform and sanitise in the schema (`.trim()`, `.toLowerCase()`, `.transform()`)
- Return all validation errors at once — don't fail on the first field:
  ```typescript
  const result = schema.safeParse(input);
  if (!result.success) {
    return { data: null, error: { code: 'VALIDATION_ERROR', message: 'Invalid input', details: result.error.flatten() } };
  }
  ```

## Pagination

- Default to cursor-based pagination for ordered lists
- Always set a maximum page size (e.g., 100) — never allow unbounded queries
- Return pagination metadata:
  ```typescript
  meta: { cursor: lastItem.id, limit: 20, total: 150, hasMore: true }
  ```
- For simple admin screens: offset pagination is fine with `page` and `limit`

## Versioning

- Prefer URL versioning for REST: `/api/v1/customers`
- For GraphQL: deprecate fields with `@deprecated(reason: "Use newField instead")`
- Never break existing clients — add new fields, don't remove old ones

## Naming

- REST: plural nouns for collections (`/customers`, not `/customer`)
- REST: kebab-case for multi-word paths (`/service-records`)
- GraphQL: camelCase for fields, PascalCase for types
- Consistent verb mapping: GET=read, POST=create, PUT=replace, PATCH=update, DELETE=remove

## Documentation

- Every endpoint must have: description, auth requirement, request shape, response shape, error codes
- Use TypeScript types as the source of truth — generate docs from types, not the other way round
