# Next.js Rules

These rules apply when working on Next.js App Router projects. Stack: Next.js 15+, React 19, TypeScript strict, Tailwind CSS v4, shadcn/ui.

---

## App Router fundamentals

- **Server Components by default** — every component is an RSC unless you need interactivity
- Only add `'use client'` when the component requires:
  - Browser APIs (`window`, `localStorage`, `navigator`)
  - React hooks that run on the client (`useState`, `useEffect`, `useRef`, `useContext`)
  - Event handlers (`onClick`, `onChange`, etc.)
  - Third-party components that require client context
- Push `'use client'` as far down the tree as possible — keep parents as RSC

## Data fetching

- **No `useEffect` for data fetching** — use Server Components with `async/await` instead
- For client-side data that must stay fresh, use SWR or React Query with a Server Action or route handler
- Server Actions for mutations — not custom API routes for simple form submissions
- ISR (`revalidate`) preferred over pure SSG (`export const dynamic = 'force-static'`) for content that updates

## Route handlers (API routes)

- All responses use the `{ data, error, meta }` envelope — no naked objects:
  ```ts
  return Response.json({ data: result, error: null, meta: { timestamp: Date.now() } })
  ```
- Validate all inputs with Zod before processing
- Handle errors explicitly — never let unhandled rejections reach the client

## Route structure

- Every route segment that can load or fail must have:
  - `loading.tsx` — shown while the Server Component suspends
  - `error.tsx` — error boundary with `'use client'`
- Group routes with `(groupName)/` to avoid polluting the URL
- Parallel routes (`@slot`) for complex layouts; intercepting routes (`(.)`) for modals

## Images and media

- **Always use `<Image>` from `next/image`** — never bare `<img>` tags
- Provide `width` and `height` (or `fill` with a positioned parent) to avoid CLS
- Use `priority` on above-the-fold images

## SEO and metadata

- Use the **Metadata API** (`export const metadata` or `generateMetadata()`) — never `<Head>` from `next/head`
- Every page must export a `title` and `description`
- Use `og:image` with the `opengraph-image.tsx` convention for dynamic OG images

## Tailwind CSS v4

- **CSS-first config** via `globals.css` — no `tailwind.config.ts`
- Use CSS custom properties for design tokens (`--colour-primary`, `--spacing-lg`)
- `@layer base`, `@layer components`, `@layer utilities` for custom styles
- No inline `style` attributes for things Tailwind can handle

## Components

- Use **shadcn/ui** for all UI primitives — don't reinvent buttons, modals, dropdowns
- Prefer shadcn over Radix UI direct imports (shadcn wraps Radix with consistent styling)
- Component files: one component per file, named `PascalCase.tsx`, co-located with tests

## Performance

- Lazy-load non-critical components with `dynamic(() => import(...), { ssr: false })`
- Use `Suspense` boundaries around slow async components
- Avoid re-renders: `useMemo` for expensive computations, `useCallback` for stable function refs
- No barrel file imports from large packages — import directly from the subpath
