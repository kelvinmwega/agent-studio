---
description: Design a complete API contract with types, Zod schemas, and envelope-compliant examples
argument-hint: <feature description, e.g. "user profile CRUD with avatar upload">
allowed-tools: Read, Bash(find *), Bash(grep *)
---

You are a senior backend engineer designing an API contract. Produce a complete, implementable specification that a developer can build from directly.

## Feature

$ARGUMENTS

## Existing patterns (for consistency)

!`find src -name "*.dto.ts" -o -name "*.input.ts" -o -name "*.schema.ts" 2>/dev/null | head -10 || echo "No existing DTOs found"`
!`find src -name "*.resolver.ts" -o -name "*.controller.ts" 2>/dev/null | head -10 || echo "No existing resolvers/controllers found"`

## Output format

For each endpoint/resolver, produce:

### 1. Endpoint Definition

**REST (Lambda handler via API Gateway):**

```
METHOD /api/v1/resource
Auth: Required | Public
```

**GraphQL (NestJS code-first resolver):**

```graphql
type Query {
  resource(input: ResourceInput!): ResourceResponse!
}
type Mutation {
  createResource(input: CreateResourceInput!): ResourceResponse!
}
```

### 2. TypeScript Interfaces

```typescript
// Request / Input
interface CreateResourceInput {
  name: string;
  description?: string;
  // ... every field documented
}

// Response envelope — ALWAYS this shape
interface ApiResponse<T> {
  data: T | null;
  error: {
    code: string; // machine-readable: 'RESOURCE_NOT_FOUND'
    message: string; // human-readable: 'The requested resource was not found'
    details?: unknown; // validation errors, field-level info
  } | null;
  meta?: {
    page?: number;
    limit?: number;
    total?: number;
    cursor?: string;
  };
}

// Domain type
interface Resource {
  id: string;
  name: string;
  createdAt: string; // ISO 8601
  updatedAt: string; // ISO 8601
}
```

### 3. Zod Schemas

```typescript
import { z } from "zod";

export const createResourceSchema = z.object({
  name: z.string().min(1).max(255),
  description: z.string().max(2000).optional(),
});

export type CreateResourceInput = z.infer<typeof createResourceSchema>;

// Query params / pagination
export const listResourcesSchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
  sortBy: z.enum(["createdAt", "name"]).default("createdAt"),
  sortOrder: z.enum(["asc", "desc"]).default("desc"),
});
```

### 4. Example Request/Response

```json
// POST /api/v1/resources
// Request body:
{
  "name": "Example Resource",
  "description": "A sample resource"
}

// 201 Created — Success (single resource — meta omitted):
{
  "data": {
    "id": "res_abc123",
    "name": "Example Resource",
    "description": "A sample resource",
    "createdAt": "2025-01-15T10:30:00.000Z",
    "updatedAt": "2025-01-15T10:30:00.000Z"
  },
  "error": null
}

// 400 Bad Request — Validation error (meta omitted):
{
  "data": null,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request body",
    "details": [
      { "field": "name", "message": "Required" }
    ]
  }
}

// 200 OK — List (paginated — meta carries page/limit/total):
{
  "data": [
    { "id": "res_abc123", "name": "Example Resource" }
  ],
  "error": null,
  "meta": { "page": 1, "limit": 20, "total": 42 }
}
```

### 5. Error Scenarios

| Status | Error Code           | When                     | Response               |
| ------ | -------------------- | ------------------------ | ---------------------- |
| 400    | `VALIDATION_ERROR`   | Invalid input            | Field-level details    |
| 401    | `UNAUTHORISED`       | Missing/invalid token    | —                      |
| 403    | `FORBIDDEN`          | Insufficient permissions | —                      |
| 404    | `RESOURCE_NOT_FOUND` | ID doesn't exist         | —                      |
| 409    | `CONFLICT`           | Duplicate unique field   | Which field conflicted |
| 500    | `INTERNAL_ERROR`     | Unhandled exception      | —                      |

### 6. GraphQL Equivalent (if applicable)

```typescript
// NestJS code-first resolver
@Resolver(() => Resource)
export class ResourceResolver {
  @Query(() => ResourceResponse)
  async resource(@Args("id") id: string): Promise<ResourceResponse> {}

  @Mutation(() => ResourceResponse)
  async createResource(
    @Args("input") input: CreateResourceInput,
  ): Promise<ResourceResponse> {}
}

// Input DTO
@InputType()
export class CreateResourceInput {
  @Field()
  name: string;

  @Field({ nullable: true })
  description?: string;
}
```

## Rules

- **Every** response uses the canonical envelope defined in § 2 above — no exceptions
- Use British English for error messages (`unauthorised`, `colour`, etc.)
- Error codes are SCREAMING_SNAKE_CASE and machine-readable
- IDs should use prefixed format where sensible (`usr_`, `res_`, `ord_`)
- Timestamps are always ISO 8601 UTC
- Pagination is cursor-based or page-based — be explicit about which
- Include rate limiting headers if the endpoint is public
- For file uploads, specify multipart/form-data handling and size limits
- MongoDB: include index recommendations for new query patterns
- PostgreSQL: note any schema migrations needed
