---
name: nextjs-patterns
description: Automatically applies Next.js 15+ App Router best practices when creating pages, layouts, components, server actions, or API routes. Triggers on file creation in app/ directory, component architecture decisions, data fetching patterns, and rendering strategy choices.
---

# Next.js App Router Patterns

When working in a Next.js 15+ App Router project, automatically apply these patterns.

## Server Components First

- Default to React Server Components (RSC) — no `'use client'` unless the component needs:
  - Event handlers (`onClick`, `onChange`, `onSubmit`)
  - React hooks (`useState`, `useEffect`, `useRef`, `useActionState`)
  - Browser-only APIs (`window`, `localStorage`, `navigator`)
- Co-locate server data fetching with the component that needs it
- Never use `useEffect` for initial data fetching — fetch in the server component

## Component Architecture

```
app/<feature>/
├── page.tsx          # RSC — data fetching + layout composition
├── loading.tsx       # Suspense fallback (skeleton matching page layout)
├── error.tsx         # Error boundary with retry ('use client')
├── layout.tsx        # Shared layout (if needed)
└── _components/      # Feature-specific client components
```

- Page = RSC that fetches data and passes to client components as props
- Interactive widgets = `'use client'` components that receive serialisable props
- Keep the `'use client'` boundary as low as possible in the component tree

## Server Actions

- Use Server Actions for mutations (create, update, delete) — not API routes
- Always validate input with Zod in the action (never trust the client)
- Return structured results: `{ success: true, data }` or `{ success: false, error }`
- Use `useActionState` (React 19) for form state management — not `useState` + manual fetch
- Revalidate data after mutations: `revalidatePath()` or `revalidateTag()`

## Data Fetching

- `fetch()` in RSC with appropriate caching:
  - Static data: `{ cache: 'force-cache' }` (default)
  - Dynamic data: `{ cache: 'no-store' }` or `{ next: { revalidate: N } }`
- Use `generateStaticParams` for static generation of dynamic routes
- Parallel data fetching: use `Promise.all()` not sequential awaits
- Stream with `<Suspense>` boundaries around slow data

## Performance

- Use `next/image` for all images (auto WebP, lazy loading, responsive)
- Use `next/font` for fonts (no layout shift, self-hosted)
- Use `next/dynamic` for heavy client components (code splitting)
- Set `priority` on above-the-fold images (LCP optimisation)
- Minimise client-side JavaScript — every `'use client'` increases bundle size

## Forms

```tsx
// React 19 pattern — useActionState
'use client';

import { useActionState } from 'react';
import { createItem } from '@/actions/items';

function CreateForm() {
  const [state, action, isPending] = useActionState(createItem, { error: null });

  return (
    <form action={action}>
      {state.error && <p role="alert">{state.error}</p>}
      <input name="title" required />
      <button type="submit" disabled={isPending}>
        {isPending ? 'Creating...' : 'Create'}
      </button>
    </form>
  );
}
```

## Error Handling

- `error.tsx` at each route segment that can fail independently
- `not-found.tsx` for 404 states (triggered by `notFound()`)
- `global-error.tsx` at the root for unhandled errors
- Loading states: `loading.tsx` skeleton matching the actual page layout (no spinners)

## Metadata

- Use `generateMetadata()` for dynamic pages, `metadata` export for static
- Always include: `title`, `description`, `openGraph` image
- Use `robots: { index, follow }` appropriately
