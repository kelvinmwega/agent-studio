# Testing Rules

These rules apply when writing or editing test files (`*.test.ts`, `*.spec.ts`, `*.test.tsx`, `*.spec.tsx`). Stack: Vitest, React Testing Library, Jest (legacy where needed).

---

## Test framework

- **Vitest** for all new unit and integration tests
- React Testing Library (RTL) for component tests — never Enzyme
- Use `@testing-library/user-event` for simulating user interactions (not `fireEvent` for complex interactions)
- Jest is acceptable only in projects that already use it — don't mix frameworks

## File structure

- Test files are **co-located** with the source file they test:
  ```
  src/
    services/
      user.service.ts
      user.service.test.ts    ← right next to the source
    components/
      UserCard.tsx
      UserCard.test.tsx
  ```
- End-to-end tests go in a top-level `e2e/` directory

## Naming conventions

```ts
describe('UserService', () => {
  describe('getUserById', () => {
    it('should return the user when found', async () => { ... })
    it('should throw NotFoundException when user does not exist', async () => { ... })
  })
})
```

- `describe` → component/service/function name
- Nested `describe` → method or scenario
- `it` → start with `should` in plain English — describes observable behaviour, not implementation

## Coverage targets

| Layer | Target |
|-------|--------|
| Services / business logic | ≥ 80% line coverage |
| React components | ≥ 60% line coverage |
| Utility functions | ≥ 90% line coverage |
| Infrastructure / config | Not required |

## What to test

- **Happy path** — the expected successful case
- **Error paths** — what happens when things go wrong (not found, invalid input, network failure)
- **Edge cases** — empty arrays, null values, boundary conditions
- Do not test implementation details — test observable behaviour
- Do not write tests just to hit coverage numbers — write tests that would catch real bugs

## No snapshot tests without justification

- Snapshot tests are brittle and rarely catch meaningful regressions
- If you use a snapshot, add a comment explaining why it's the right approach
- Prefer explicit assertions over snapshots for component tests

## Mocking strategy

- Mock at the **module boundary** — mock the service, not internal methods
- Use `vi.mock()` (Vitest) or `jest.mock()` at the top of the file
- Mock external services (HTTP, database, email) — don't hit real endpoints in unit tests
- Prisma: use `jest-mock-extended` or a manual mock of the PrismaClient
- Don't mock things you own — integration-test your own code together

## React Testing Library

- Prefer **semantic queries** in this priority order: `getByRole` › `getByLabelText` › `getByText` › `getByDisplayValue` › `getByAltText` › `getByTitle` › `getByTestId`. Reach for `getByTestId` only when no semantic query is viable (e.g., a presentational element with no accessible name).
  ```tsx
  // ✅ — maps to how a real user (or assistive tech) finds the element
  screen.getByRole('button', { name: 'Submit' })
  screen.getByLabelText('Email address')

  // ⚠️ — acceptable only when semantic queries can't reach it
  screen.getByTestId('progress-bar-track')

  // ❌ — fragile, couples tests to style
  document.querySelector('.btn-primary')
  ```
  This priority is the same one used in `.claude/commands/review/test-plan.md` and the `senior-frontend-engineer` agent prompt — keep them in sync if you edit either.
- Use `getBy*` when the element must exist; `queryBy*` when checking absence; `findBy*` for async
- Assert on what the user sees, not component state: `expect(screen.getByText('Success')).toBeInTheDocument()`
- Wrap async interactions in `await userEvent.click(...)` — not `fireEvent` for multi-step flows

## Setup and teardown

- Use `beforeEach` to reset mocks: `vi.clearAllMocks()`
- Avoid `beforeAll` for stateful setup — it causes test pollution
- Clean up side effects in `afterEach` (timers, DOM mutations, open handles)
