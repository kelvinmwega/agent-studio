---
name: performance-awareness
description: Automatically flags performance anti-patterns when writing database queries, React components, API handlers, or build configurations. Triggers on N+1 query patterns, unnecessary re-renders, missing indexes, unbounded queries, large bundle imports, and missing caching.
---

# Performance Awareness

When writing code, automatically watch for these performance anti-patterns and apply the correct patterns.

## Database Performance

### N+1 Query Detection
```typescript
// BAD — N+1: one query per customer
const customers = await prisma.customer.findMany();
for (const customer of customers) {
  customer.vehicles = await prisma.vehicle.findMany({ where: { customerId: customer.id } });
}

// GOOD — single query with include
const customers = await prisma.customer.findMany({
  include: { vehicles: true },
});
```

### Unbounded Queries
```typescript
// BAD — returns all records
const records = await prisma.serviceRecord.findMany();

// GOOD — always paginate
const records = await prisma.serviceRecord.findMany({
  take: limit,
  skip: cursor ? 1 : 0,
  cursor: cursor ? { id: cursor } : undefined,
});
```

### Missing Indexes
- If a query filters on a column, that column needs an index
- Composite indexes for multi-column WHERE clauses
- Sort columns in composite indexes: equality filters first, then range/sort

### Over-fetching
```typescript
// BAD — fetches all columns including large text fields
const users = await prisma.user.findMany();

// GOOD — select only needed fields
const users = await prisma.user.findMany({
  select: { id: true, name: true, email: true },
});
```

## React Performance

### Unnecessary Client Components
```tsx
// BAD — 'use client' just to display data
'use client';
export function UserList({ users }: Props) {
  return <ul>{users.map(u => <li key={u.id}>{u.name}</li>)}</ul>;
}

// GOOD — Server Component (default)
export function UserList({ users }: Props) {
  return <ul>{users.map(u => <li key={u.id}>{u.name}</li>)}</ul>;
}
```

### Heavy Imports
```typescript
// BAD — imports entire library
import _ from 'lodash';
_.debounce(fn, 300);

// GOOD — tree-shakeable import or native
import debounce from 'lodash/debounce';
// Or even better: use a lightweight alternative or implement in 5 lines
```

### Missing Suspense Boundaries
```tsx
// BAD — entire page waits for slowest data
export default async function Page() {
  const [fast, slow] = await Promise.all([getFast(), getSlow()]);
  return <><Fast data={fast} /><Slow data={slow} /></>;
}

// GOOD — stream slow content
export default async function Page() {
  const fast = await getFast();
  return (
    <>
      <Fast data={fast} />
      <Suspense fallback={<SlowSkeleton />}>
        <SlowSection />
      </Suspense>
    </>
  );
}
```

## API Performance

### Missing Caching
- Static or rarely-changing data: use ISR (`revalidate: 3600`)
- User-specific data: use `cache: 'no-store'` (don't cache)
- Expensive computations: cache the result with a TTL
- CDN: set appropriate `Cache-Control` headers

### Response Size
- Don't return large objects when the client only needs a summary
- Use `select` to limit database fields returned in API responses
- Paginate list endpoints — never return all records
- Compress responses: enable gzip/brotli at the infrastructure level

## Build Performance

- Dynamic imports for routes and heavy components
- Analyse bundle: `@next/bundle-analyzer` to find bloat
- Avoid barrel files (`index.ts` re-exports) in large modules — they prevent tree shaking
- Image optimisation: `next/image` with appropriate `sizes` prop
