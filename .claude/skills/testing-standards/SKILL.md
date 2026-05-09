---
name: testing-standards
description: Automatically enforces testing best practices when writing or modifying test files, creating new features, or fixing bugs. Triggers on test file creation, feature implementation, bug fixes, and TDD workflows. Ensures co-located tests, proper mocking, and behaviour-driven assertions.
---

# Testing Standards

When writing tests or implementing features that require tests, automatically apply these standards.

## Test Structure

- Co-locate tests: `feature.ts` → `feature.test.ts` (same directory)
- Use descriptive test names that read as specifications:
  ```typescript
  describe('CustomerService', () => {
    describe('create', () => {
      it('creates a customer with valid input', async () => { ... });
      it('rejects duplicate email addresses', async () => { ... });
      it('trims whitespace from name fields', async () => { ... });
    });
  });
  ```
- Group by feature/method, not by test type
- Each test should be independent — no shared mutable state between tests

## What to Test

- *Test behaviour, not implementation* — assert what the code does, not how
- Every new feature needs tests covering: happy path, validation errors, edge cases
- Every bug fix needs a regression test that would have caught the bug
- Server Actions: test with valid input, invalid input, missing auth, and concurrent access
- Components: test user interactions and rendered output, not internal state

## Assertion Patterns

```typescript
// Good — tests behaviour
expect(result.data?.name).toBe('John');
expect(result.error).toBeNull();

// Bad — tests implementation
expect(mockPrisma.customer.create).toHaveBeenCalledWith({ ... });
```

- Use `toEqual` for deep object comparison, `toBe` for primitives
- Use `toMatchObject` for partial matching (don't assert on every field)
- Test error cases explicitly — don't just test the happy path

## Mocking Strategy

- Mock external dependencies (database, APIs, file system) — not internal logic
- Use Vitest's `vi.mock()` for module-level mocks
- Prefer dependency injection over global mocking where possible
- Reset mocks between tests: `beforeEach(() => vi.restoreAllMocks())`
- For Prisma: mock the client, not individual queries:
  ```typescript
  vi.mock('@/lib/prisma', () => ({
    prisma: {
      customer: {
        findMany: vi.fn(),
        create: vi.fn(),
      },
    },
  }));
  ```

## React Component Testing

- Use React Testing Library — test from the user's perspective
- Query by role, label, or text — not by test ID or class name:
  ```typescript
  // Good
  screen.getByRole('button', { name: 'Submit' });
  screen.getByLabelText('Email address');

  // Avoid
  screen.getByTestId('submit-button');
  screen.querySelector('.btn-primary');
  ```
- Use `userEvent` over `fireEvent` (simulates real user behaviour):
  ```typescript
  const user = userEvent.setup();
  await user.click(screen.getByRole('button', { name: 'Delete' }));
  ```
- Test loading and error states, not just success
- For Server Components: test the data fetching logic separately from the UI

## Coverage

- Aim for 80%+ coverage on business logic, not 100% on everything
- Untested code is fine if it's: boilerplate, configuration, or type definitions
- Don't write tests just to hit coverage numbers — test what matters

## Test Data

- Use factory functions for test data (not inline object literals everywhere):
  ```typescript
  function buildCustomer(overrides?: Partial<Customer>): Customer {
    return {
      id: 'cuid_test_123',
      name: 'Jane Smith',
      email: 'jane@example.com',
      createdAt: new Date('2026-01-01'),
      ...overrides,
    };
  }
  ```
- Use realistic data — not "test", "foo", "bar"
- Never use production data in tests
