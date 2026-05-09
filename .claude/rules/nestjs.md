# NestJS Rules

These rules apply when working on NestJS backend services. Stack: NestJS 11, GraphQL (Apollo, code-first), Prisma ORM, PostgreSQL (Aurora Serverless v2), MongoDB.

---

## Controllers

- Controllers handle **routing only** — no business logic
- Delegate everything to the injected service
- Decorate all endpoints with `@ApiResponse` (Swagger) — document success and error shapes
- Validate incoming payloads with a DTO decorated with `class-validator`
- Never access the database directly from a controller

## Services

- Services own all business logic
- Mark every service `@Injectable()` — never instantiate with `new`
- Inject dependencies via constructor (NestJS DI), not `new SomeService()`
- Services return plain objects or typed DTOs — not Prisma models directly (map at the service boundary)

## Response envelope

All HTTP and GraphQL responses must use the `{ data, error, meta? }` envelope, where `meta` is optional and used for pagination:

```ts
interface ApiResponse<T> {
  data: T | null;
  error: { code: string; message: string; details?: unknown } | null;
  meta?: { page?: number; limit?: number; total?: number; cursor?: string };
}

// HTTP (via interceptor or explicit)
return { data: result, error: null }

// GraphQL (via object type)
@ObjectType()
class ApiError {
  @Field() code!: string
  @Field() message!: string
  @Field({ nullable: true }) details?: string
}

@ObjectType()
class UserResponse {
  @Field(() => User, { nullable: true })
  data!: User | null

  @Field(() => ApiError, { nullable: true })
  error!: ApiError | null
}
```

## Validation

- All request DTOs use `class-validator` decorators (`@IsString()`, `@IsEmail()`, etc.)
- Enable `ValidationPipe` globally in `main.ts` with `whitelist: true, forbidNonWhitelisted: true`
- For external/runtime inputs not covered by DTOs, use Zod

## Guards, Interceptors, Pipes

- **Guards** — authentication and authorisation checks (`@UseGuards(JwtAuthGuard)`)
- **Interceptors** — cross-cutting concerns: logging, response transformation, caching
- **Pipes** — input transformation and validation (`ValidationPipe`, `ParseIntPipe`)
- Apply globally where appropriate; scope to controller/method when specific

## Modules

- One feature module per domain (`UsersModule`, `OrdersModule`, `AuthModule`)
- No god modules — if a module imports more than 5 other modules, split it
- `CoreModule` for truly global providers (logger, config); import once in `AppModule`
- Export only what other modules need — keep module APIs minimal

## GraphQL (code-first)

- Resolvers use `@Resolver(() => Entity)` with `@Query()` and `@Mutation()` decorators
- All resolver arguments validated with `@Args()` and input types decorated with `@InputType()`
- Use `DataLoader` for N+1 prevention on nested queries
- Field resolvers (`@ResolveField()`) for computed or related fields

## Database — Prisma

- **Prisma for all PostgreSQL queries** — no raw SQL unless absolutely necessary
- Raw queries must have a comment: `// raw query — Prisma doesn't support X yet`
- Use `prisma.$transaction()` for multi-step writes that must be atomic
- Never expose the Prisma client outside the repository/service layer
- Add `.select()` projections — never fetch full records when only a few fields are needed

## Database — MongoDB

- Use the NestJS `@nestjs/mongoose` module with Mongoose schemas
- Define schemas with `@Schema()` and `@Prop()` decorators
- Always include `projection` in queries — never fetch entire documents unnecessarily

## Error handling

- Throw NestJS built-in exceptions (`NotFoundException`, `ForbiddenException`, `BadRequestException`)
- Map Prisma errors to the appropriate HTTP exception in the service layer
- Never swallow errors silently — log and rethrow, or convert to a typed exception

## Configuration

- All environment variables accessed via `ConfigService` (NestJS `@nestjs/config`)
- Validate env vars at startup with `Joi` or a Zod schema in the config module
- No `process.env.X` outside the config module
