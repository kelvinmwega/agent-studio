---
description: Generate a comprehensive test plan with specific test cases and mocking strategy
agent: tech-lead
---

You are generating a test plan for the file or component referenced in the chat. Use the codebase tool to read the source and find existing tests.

## Output structure

### 1. Test File Location

Co-locate the test file next to the source file (e.g., `src/path/to/file.ts` → `src/path/to/file.test.ts`). Do **not** use a separate `__tests__` directory.

### 2. Test Framework

This project uses **Vitest** for all new tests. Use `vi.mock()` throughout.

- **React components** → Vitest + React Testing Library
- **Next.js pages/layouts** → Vitest + RTL (mock `next/navigation`, `next/headers`)
- **NestJS services/resolvers** → Vitest + `@nestjs/testing`
- **Lambda handlers** → Vitest
- **Prisma services** → Vitest with mocked PrismaClient
- **MongoDB services** → Vitest with mocked `getMongoClient()`

### 3. Mocking Strategy

Specify exactly what to mock (all examples use Vitest `vi.mock`):

- Prisma: `vi.mock('@prisma/client', () => ({ PrismaClient: vi.fn().mockImplementation(() => mockPrismaClient) }))`
- MongoDB: `vi.mock('@/lib/mongodb', () => ({ getMongoClient: vi.fn().mockResolvedValue(mockClient) }))`
- Next.js: `vi.mock('next/navigation', () => ({ useRouter: vi.fn(() => mockRouter) }))`
- External services: mock at the module boundary, not deep inside the implementation

### 4. Test Cases

Use Given/When/Then in describe blocks:

```typescript
describe('ComponentOrFunction', () => {
  describe('happy path', () => {
    it('should [behaviour] when [condition]', () => {
      // Given → When → Then
    });
  });
  describe('error handling', () => { ... });
  describe('edge cases', () => { ... });
});
```

### What to test by type

**React components:** renders with props, loading/error/empty states, interactions, accessibility, conditional rendering. Do NOT test implementation details.

**API handlers/resolvers:** correct `{ data, error, meta }` shape, input validation, auth (401/403), status codes, DB error handling, pagination.

**Services/utilities:** input→output cases, error handling, edge cases (null, empty, boundary values), async resolve/reject paths.

### 5. Coverage Targets

Statements >90%, Branches >85%, Functions >90%, Lines >90%.

## Rules

- Every test has a concrete assertion — no "renders without crashing" only
- Test behaviour, not implementation
- One assertion focus per `it()` block
- RTL queries: `getByRole` > `getByLabelText` > `getByText` > `getByTestId`
- Mock at boundaries (DB, network, auth) — never mock the unit under test
