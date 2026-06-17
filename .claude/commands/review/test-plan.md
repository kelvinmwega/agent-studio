---
description: Generate a comprehensive test plan with specific test cases and mocking strategy
argument-hint: <file or component path>
allowed-tools: Bash(git *), Bash(grep *), Bash(cat *), Bash(find *), Read
---

You are generating a test plan for the given file. Produce specific, implementable test cases — not vague "should work correctly" entries.

## Target

File: $ARGUMENTS

### Source code

!`cat -- "$ARGUMENTS" 2>/dev/null || echo "File not found: $ARGUMENTS"`

### Existing tests (if any)

!`find . -path "*/test*" \( -name "*.test.*" -o -name "*.spec.*" \) 2>/dev/null | grep -i -- "$(basename -- "$ARGUMENTS" .ts | sed 's/\.tsx$//')" | head -5`

### Imports and dependencies

!`grep -E "^import|^from|require\(" -- "$ARGUMENTS" 2>/dev/null | head -20`

## Instructions

Generate a complete test plan with this structure:

### 1. Test File Location

Co-locate the test file next to the source file:

- `src/path/to/file.ts` → `src/path/to/file.test.ts`
- `src/path/to/Component.tsx` → `src/path/to/Component.test.tsx`

Do **not** use a separate `__tests__` directory — tests live alongside the code they test.

### 2. Test Framework

Determine based on file type:

- **React components** → Vitest + React Testing Library
- **Next.js pages/layouts** → Vitest + RTL (mock `next/navigation`, `next/headers`)
- **NestJS services/resolvers** → Vitest + `@nestjs/testing`
- **Lambda handlers** → Vitest
- **Utility functions** → Vitest
- **Prisma services** → Vitest with mocked PrismaClient
- **MongoDB services** → Vitest with mocked `getMongoClient()`

This project uses **Vitest** for all new tests. Use `vi.mock()` throughout.

### 3. Mocking Strategy

Specify exactly what to mock and how. All examples use Vitest (`vi.mock`):

```typescript
// Prisma
vi.mock("@prisma/client", () => ({
  PrismaClient: vi.fn().mockImplementation(() => mockPrismaClient),
}));

// MongoDB
vi.mock("@/lib/mongodb", () => ({
  getMongoClient: vi.fn().mockResolvedValue(mockClient),
}));

// Next.js
vi.mock("next/navigation", () => ({
  useRouter: vi.fn(() => mockRouter),
  useSearchParams: vi.fn(() => mockSearchParams),
}));

// External services
vi.mock("@/lib/stripe", () => ({
  /* ... */
}));
```

### 4. Test Cases

For each test case, use Given/When/Then:

```typescript
describe("ComponentOrFunction", () => {
  describe("happy path", () => {
    it("should [expected behaviour] when [condition]", () => {
      // Given: setup state and mocks
      // When: trigger action
      // Then: assert outcome
    });
  });

  describe("error handling", () => {
    it("should [error behaviour] when [error condition]", () => {});
  });

  describe("edge cases", () => {
    it("should [edge behaviour] when [edge condition]", () => {});
  });
});
```

### 5. Coverage Targets

Apply the per-layer targets in `.claude/rules/testing.md` § Coverage targets — do not restate fixed numbers here, they would drift out of sync.

### What to test

**For React components:**

- Renders correctly with required props
- Renders loading/error/empty states
- User interactions (click, type, submit) trigger correct behaviour
- Accessibility: correct roles, labels, keyboard navigation
- Conditional rendering based on props/state
- Does NOT test implementation details (internal state, method calls)

**For API handlers/resolvers:**

- Returns correct envelope `{ data, error, meta }` shape
- Validates input (rejects invalid payloads with appropriate error)
- Handles auth (401 for unauthenticated, 403 for unauthorised)
- Returns correct HTTP status codes
- Handles database errors gracefully
- Pagination metadata is correct (if applicable)

**For services/utilities:**

- Pure function: input → expected output for multiple cases
- Error cases: invalid input, null/undefined, empty arrays
- Edge cases: boundary values, large inputs, Unicode, empty strings
- Async: resolved and rejected paths

**For Terraform (if .tf file):**

- `terraform validate` passes
- `terraform plan` shows expected resources
- No drift from expected state

## Rules

- Every test case must have a concrete assertion, not just "renders without crashing"
- Test behaviour, not implementation
- Each `it()` block should test ONE thing
- Use descriptive test names that read as documentation
- For RTL: prefer `getByRole` > `getByLabelText` > `getByText` > `getByTestId`
- Mock at boundaries (DB, network, auth) — don't mock the thing under test
