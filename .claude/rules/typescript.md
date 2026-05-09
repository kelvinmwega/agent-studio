# TypeScript Rules

These rules apply when working on `.ts` and `.tsx` files. They enforce the strict TypeScript conventions used across all projects in this stack.

---

## Strict mode

- `strict: true` in every `tsconfig.json` — no exceptions
- `noImplicitAny`, `strictNullChecks`, `noUncheckedIndexedAccess` must all be enabled

## `any` policy

- **Never use `any`** — it defeats the purpose of TypeScript
- If you genuinely need escape-hatch typing, use `unknown` and narrow explicitly
- The only acceptable `any` is in test utilities or third-party type shims — must have a comment: `// eslint-disable-next-line @typescript-eslint/no-explicit-any — reason`
- Prefer `unknown` for error handling: `catch (err: unknown)`

## Type assertions

- **Avoid `as` assertions in normal code paths** — prefer proper typing, generics, and type guards
- The only acceptable use of `as` is when narrowing from `unknown` after a preceding runtime check (Zod parse, `typeof`, `instanceof`, or a custom type guard)
- Never use `as` (including `as unknown as T`) just to silence a TypeScript error or bypass type checking — fix the types or the runtime validation instead

## Exhaustive patterns

- `switch` on a discriminated union must handle every case
- Use an exhaustive check helper for default branches:
  ```ts
  function assertNever(value: never): never {
    throw new Error(`Unhandled value: ${JSON.stringify(value)}`)
  }
  ```

## External input validation

- All user input, API responses, and environment variables must be validated with **Zod**
- No manual type assertions on JSON payloads — parse with `z.parse()` or `z.safeParse()`
- Zod schemas live alongside the types they validate (`user.schema.ts` next to `user.types.ts`)

## Naming conventions

| Kind | Convention | Example |
|------|-----------|---------|
| Types / Interfaces | `PascalCase` | `UserProfile`, `ApiResponse` |
| Variables / Functions | `camelCase` | `getUserById`, `isLoading` |
| Constants | `SCREAMING_SNAKE_CASE` | `MAX_RETRY_COUNT` |
| `as const` objects / union types | `PascalCase` for exported, `camelCase` for internal | `type Status = 'active' \| 'inactive'` |
| Files | `kebab-case` | `user-service.ts`, `auth.guard.ts` |

## Import order

Enforced by ESLint (`import/order`). Group in this order, separated by blank lines:

1. External packages (`react`, `next`, `zod`, etc.)
2. Internal packages / path aliases (`@/lib`, `@layer/*`)
3. Relative imports (`../utils`, `./types`)

## No barrel files in libraries

- Avoid `index.ts` re-exports in shared packages — they bloat bundles and break tree-shaking
- Export directly from the source file; let the consumer import the specific module
- Exception: a single `index.ts` at the package root is fine for the public API surface

## No enums

- **Do not use TypeScript `enum`** — they compile to unexpected JavaScript and cause issues with tree-shaking
- Use `as const` objects + a union type instead:
  ```ts
  // ✅
  const Status = { ACTIVE: 'active', INACTIVE: 'inactive' } as const;
  type Status = typeof Status[keyof typeof Status]; // 'active' | 'inactive'

  // ❌
  enum Status { ACTIVE, INACTIVE }
  ```

## Other

- Prefer `interface` over `type` for object shapes (easier to extend, better error messages)
- Use `type` for unions, intersections, and utility types
- `readonly` on arrays and object properties where mutation is not intended
- No `namespace` — use ES modules
