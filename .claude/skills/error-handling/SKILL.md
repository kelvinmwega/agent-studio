---
name: error-handling
description: Automatically applies structured error handling when writing try/catch blocks, API error responses, form validation, database error mapping, or service boundaries. Triggers on error handling code, catch blocks, validation logic, and boundary layer implementation.
---

# Error Handling Patterns

When writing error handling code, automatically apply these structured patterns.

## Principle: Fail Fast, Recover Gracefully

- Validate inputs at the boundary (Zod) — don't propagate invalid data
- Use early returns for error conditions — don't nest happy path in else blocks
- Catch specific errors, not generic `catch (error)` everywhere
- Log the full error internally, return a safe error to the client

## Service Layer Pattern

```typescript
// Define domain errors
class AppError extends Error {
  constructor(
    public readonly code: string,
    message: string,
    public readonly statusCode: number = 500,
    public readonly details?: unknown,
  ) {
    super(message);
    this.name = 'AppError';
  }
}

// Specific error factories
const notFound = (resource: string, id: string) =>
  new AppError(`${resource.toUpperCase()}_NOT_FOUND`, `${resource} with ID ${id} not found`, 404);

const conflict = (message: string) =>
  new AppError('CONFLICT', message, 409);

const validationError = (details: unknown) =>
  new AppError('VALIDATION_ERROR', 'Invalid input', 422, details);
```

## Database Error Mapping

```typescript
import { PrismaClientKnownRequestError } from '@prisma/client/runtime/library';

function handlePrismaError(error: unknown): AppError {
  if (error instanceof PrismaClientKnownRequestError) {
    switch (error.code) {
      case 'P2002': // Unique constraint
        return conflict(`A record with this ${(error.meta?.target as string[])?.join(', ')} already exists`);
      case 'P2025': // Not found
        return notFound('Record', 'unknown');
      case 'P2003': // Foreign key
        return new AppError('RELATED_RECORD_NOT_FOUND', 'Related record does not exist', 400);
      default:
        return new AppError('DATABASE_ERROR', 'A database error occurred', 500);
    }
  }
  return new AppError('INTERNAL_ERROR', 'An unexpected error occurred', 500);
}
```

## Server Action Pattern

```typescript
'use server';

import { z } from 'zod';

const schema = z.object({ name: z.string().trim().min(1) });

type ActionState = {
  success: boolean;
  error?: string;
  fieldErrors?: Record<string, string[]>;
};

async function createItem(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const parsed = schema.safeParse(Object.fromEntries(formData));

  if (!parsed.success) {
    return {
      success: false,
      error: 'Please fix the errors below',
      fieldErrors: parsed.error.flatten().fieldErrors,
    };
  }

  try {
    await prisma.item.create({ data: parsed.data });
    revalidatePath('/items');
    return { success: true };
  } catch (error) {
    const appError = handlePrismaError(error);
    return { success: false, error: appError.message };
  }
}
```

## API Route Pattern

```typescript
export async function GET(request: NextRequest) {
  try {
    const data = await fetchData();
    return NextResponse.json({ data, error: null });
  } catch (error) {
    if (error instanceof AppError) {
      return NextResponse.json(
        { data: null, error: { code: error.code, message: error.message } },
        { status: error.statusCode },
      );
    }
    // Log unexpected errors with structured logger (pino, winston, or NestJS Logger)
    logger.error({ err: error, path: request.nextUrl.pathname }, 'Unhandled error');
    return NextResponse.json(
      { data: null, error: { code: 'INTERNAL_ERROR', message: 'An unexpected error occurred' } },
      { status: 500 },
    );
  }
}
```

## Rules

- Never swallow errors silently (`catch (e) { /* nothing */ }`)
- Never expose internal error details to clients (stack traces, SQL, file paths)
- Always log errors with context (request ID, user ID, input that caused the error)
- Use `unknown` type for catch variables: `catch (error: unknown)`
- Check error type before accessing properties: `if (error instanceof Error)`
- For async/await: prefer try/catch over `.catch()` chains for readability
- Circuit breaker: if an external service fails repeatedly, stop retrying and return a cached/fallback response
