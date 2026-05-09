---
name: security-first
description: Automatically enforces secure coding patterns when writing authentication, authorisation, API endpoints, database queries, or handling user input. Triggers on auth flows, middleware, route handlers, Prisma queries with user input, env/secrets handling, and CORS/CSP configuration.
---

# Security-First Development

When writing or modifying code that handles authentication, authorisation, user input, API endpoints, database queries, or secrets management, automatically apply these security patterns.

## Authentication & Authorisation

- Never store passwords in plain text — use bcrypt with cost factor ≥ 12
- JWT tokens must have expiry (`exp`) — default 15 minutes for access, 7 days for refresh
- Refresh token rotation: invalidate the old token when issuing a new one
- Session tokens must be HTTP-only, Secure, SameSite=Strict cookies
- Always validate JWT signature AND expiry — never trust claims without verification
- RBAC checks happen at the route/resolver level, not in the frontend

## Input Validation

- Validate ALL user input server-side with Zod — never trust client validation alone
- Use `z.string().trim()` on text inputs to prevent whitespace attacks
- Sanitise HTML output to prevent XSS — use `DOMPurify` or framework escaping
- Never use `dangerouslySetInnerHTML` without sanitisation
- Validate file uploads: check MIME type, file size, and extension server-side
- Use parameterised queries — never interpolate user input into SQL/NoSQL queries

## API Security

- Apply rate limiting to all public endpoints (especially auth endpoints)
- Return consistent error shapes — never leak stack traces, internal paths, or query details
- Use the envelope pattern: `{ data, error, meta }` — never throw raw errors to clients
- Set response headers: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`
- CORS: never use `origin: '*'` in production — whitelist specific origins
- CSP headers: define a strict Content Security Policy

## Database

- Use Prisma's parameterised queries — never use `$queryRaw` with string interpolation
- Apply `select` or `include` to limit returned fields — never return password hashes
- Validate IDs with `z.string().cuid()` or `.uuid()` before database lookups
- Use transactions for multi-step mutations that must be atomic

## Secrets & Configuration

- Never hardcode API keys, passwords, or connection strings in source code
- Use environment variables via `process.env` — validate presence at startup
- Check `.gitignore` includes: `.env`, `.env.local`, `*.pem`, `*.key`, `terraform.tfvars`
- Never log secrets — redact sensitive fields before logging

## Dependencies

- Pin exact versions in production (`--save-exact`)
- Review new dependencies before adding: check maintenance status, licence, bundle size
- Run `npm audit` as part of CI — fail the build on critical/high vulnerabilities
