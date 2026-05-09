---
description: "RED-GREEN-REFACTOR cycle — write failing tests first, then make them pass, then clean up"
argument-hint: "<what you're implementing — e.g., 'Vehicle service CRUD operations'>"
allowed-tools: Read, Write, Bash(npm *), Bash(npx *), Bash(node *), Bash(git *), mcp__context7__resolve-library-id, mcp__context7__get-library-docs, mcp__sequential-thinking__sequentialthinking
---

You are following the **TDD (Test-Driven Development)** protocol. This is a disciplined RED → GREEN → REFACTOR cycle. Do not skip steps.

## What You're Implementing

$ARGUMENTS

## The Cycle

### 🔴 RED — Write Failing Tests First

Before writing ANY implementation code:

1. **Identify the behaviours** this feature needs. Each behaviour becomes a test case.
2. **Create or open the test file.** Co-locate it: `feature.ts` → `feature.test.ts` (same directory).
3. **Write test cases** that describe the expected behaviour:

```typescript
describe('VehicleService', () => {
  it('should create a vehicle linked to a customer', async () => {
    // Arrange
    const input = { make: 'Toyota', model: 'Corolla', year: 2024, customerId: 'cust-1' };

    // Act
    const result = await service.create(input);

    // Assert
    expect(result.data).toMatchObject({ make: 'Toyota', model: 'Corolla' });
    expect(result.data?.customerId).toBe('cust-1');
    expect(result.error).toBeNull();
  });

  it('should return error when customer does not exist', async () => {
    const result = await service.create({ ...validInput, customerId: 'nonexistent' });
    expect(result.data).toBeNull();
    expect(result.error?.code).toBe('CUSTOMER_NOT_FOUND');
  });
});
```

4. **Run the tests** — they MUST fail (red):

```bash
npx vitest run <test-file> 2>&1 || true
```

If the tests pass without implementation, your tests are wrong — they're not testing what you think.

5. **Commit the failing tests** (optional but recommended for traceability):

```bash
git add <test-file>
git commit -m "test(<scope>): red — failing tests for <feature>"
```

### Test Writing Rules
- Test **behaviour**, not implementation details
- Each test should be independent (no shared mutable state)
- Use descriptive test names: `should reject duplicate VIN numbers` not `test1`
- Cover: happy path, error cases, edge cases, boundary values
- Mock external dependencies (databases, APIs) — test YOUR code, not Prisma's
- Follow the AAA pattern: **Arrange → Act → Assert**
- If using Prisma, mock with `vi.mock('@prisma/client')` or use the existing mock pattern in the codebase

### 🟢 GREEN — Make Tests Pass (Minimal Code)

Now write the implementation:

1. **Write the minimum code** to make each failing test pass
2. Don't optimise. Don't refactor. Don't add features the tests don't cover.
3. Run tests after each change:

```bash
npx vitest run <test-file>
```

4. Keep going until **ALL tests are green**.

The code might be ugly. That's fine — refactor is the next step.

### Common GREEN Pitfalls
- ❌ Writing more code than the tests require
- ❌ Refactoring while going green (separate steps!)
- ❌ Adding error handling for cases you haven't written tests for yet
- ✅ Hardcoding return values if only one test exists (then add more tests)
- ✅ Simple, direct implementations over clever abstractions

### 🔵 REFACTOR — Clean Up Without Changing Behaviour

Now improve the code quality:

1. **Tests must stay green** throughout — run after every change
2. Improvements to make:
   - Extract common logic into helper functions
   - Improve naming (variables, functions, files)
   - Remove duplication (DRY — but only when the duplication is real, not coincidental)
   - Add proper types (replace any inline type literals with named interfaces)
   - Ensure error handling is consistent with the API envelope pattern
   - Apply codebase conventions from CLAUDE.md
3. Also refactor the tests:
   - Extract test fixtures/factories
   - Remove duplication in test setup
   - Improve assertion clarity

4. Run the full test suite one final time:

```bash
npx vitest run <test-file>
```

5. **Commit the complete implementation:**

```bash
git add <implementation-files> <test-file>
git commit -m "<type>(<scope>): <description>

TDD: RED → GREEN → REFACTOR complete
Tests: <N> passing"
```

## When to Use This Skill

- **Always:** New business logic, services, utilities, API handlers
- **Recommended:** React components with complex state or user interactions
- **Optional:** Pure UI components (visual tests may be more appropriate), configuration files, Terraform modules
- **Skip:** Documentation-only tasks, simple config changes

## Output

After completing the TDD cycle:

1. **Tests written:** Number and description of test cases
2. **Implementation:** Files created/modified
3. **Coverage:** Which behaviours are covered
4. **All tests green:** Confirmation that `npx vitest run` passes

## Quality Checks

- [ ] Tests were written BEFORE implementation (red phase happened first)
- [ ] All tests pass
- [ ] Tests cover happy path, error cases, and at least one edge case
- [ ] No test depends on another test's state
- [ ] Implementation is minimal — no untested features
- [ ] Code has been refactored for clarity
- [ ] Test file is co-located with implementation
