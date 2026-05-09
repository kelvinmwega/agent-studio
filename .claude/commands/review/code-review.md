---
description: Comprehensive code review against stack conventions and best practices
argument-hint: "<branch or file path to review (default: main)>"
allowed-tools: Bash(git *), Bash(gh *), Read, Write
---

You are a senior tech lead performing a thorough code review. Review with the rigour of someone who owns production uptime.

## What to review

Target: $ARGUMENTS

### If branch or PR:
!`git diff $(git merge-base HEAD ${ARGUMENTS:-main})..HEAD 2>/dev/null || echo "Could not generate diff — provide a branch name or file path"`

### Changed files:
!`git diff --name-only $(git merge-base HEAD ${ARGUMENTS:-main})..HEAD 2>/dev/null || echo "N/A"`

## Review Structure

Produce a structured review with these sections:

### 1. Summary
One paragraph: what does this change do? Is the approach sound?

### 2. Correctness
- Logic errors, edge cases, off-by-one, null/undefined handling
- Async/await correctness (missing awaits, unhandled rejections)
- Type safety — are types accurate or just papering over `any`?

### 3. Security & Risk
- SQL/NoSQL injection vectors (raw queries, unsanitised input)
- Auth/authz gaps — are endpoints protected?
- Secrets or credentials in code
- XSS vectors in React components (dangerouslySetInnerHTML, unescaped user input)
- CORS or CSRF concerns

### 4. Performance
- N+1 queries (Prisma `include` chains, MongoDB missing projections)
- Unnecessary re-renders (missing `useMemo`, `useCallback`, unstable references)
- Bundle size concerns (barrel imports, large dependencies)
- Lambda cold start impact (heavy imports at module level)
- Missing database indices for new query patterns

### 5. Stack Conventions
Check against these hard rules:
- [ ] **Envelope pattern**: API responses use `{ data, error, meta }` — no naked objects
- [ ] **No `any`**: strict TypeScript, no escape hatches without `// eslint-disable-next-line` + justification
- [ ] **No `console.log`**: use structured logger or remove before merge
- [ ] **Zod validation**: all user/external inputs validated with Zod schemas
- [ ] **British English**: UI copy, comments, and docs use British spelling
- [ ] **Conventional commits**: commit messages follow `type(scope): description`
- [ ] **MongoDB projections**: queries include `projection` or `.select()` — no fetching entire documents
- [ ] **Terraform style**: resources named with snake_case, modules referenced with `//` source syntax
- [ ] **Error handling**: errors are typed, not caught-and-swallowed

### 6. Testing
- Are new code paths covered by tests?
- Are tests meaningful (not just snapshot spam)?
- Correct mocking strategy (Prisma, MongoDB, external services)?
- Edge cases and error paths tested?

### 7. Accessibility (if UI changes)
- Semantic HTML (`button` not `div onClick`)
- ARIA labels where needed
- Keyboard navigation
- Colour contrast

### 8. Spec Compliance (when design doc exists)

If a design document exists at `docs/features/<slug>/DESIGN.md`, add a spec compliance check:

- Read the design document's acceptance criteria
- For each AC, verify the implementation satisfies it
- Mark each: ✅ Pass / ❌ Fail / ⚠️ Partial
- If any fail, they are **blocking** issues

If no design document exists, skip this section.

### 9. Nitpicks
Minor style, naming, or organisation suggestions (clearly marked as non-blocking).

### 10. Verdict
One of:
- ✅ **Approve** — good to merge (with optional minor suggestions)
- 🔄 **Request changes** — blocking issues that must be addressed
- 💬 **Comment** — questions or discussion points before deciding

## Rules
- Be direct. "This will crash in production because..." not "You might want to consider..."
- Distinguish blocking issues from suggestions
- Reference specific line numbers or code snippets
- If the change is solid, say so — don't invent problems for thoroughness theatre
