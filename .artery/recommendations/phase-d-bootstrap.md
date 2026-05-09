# Recommendations: Phase D Bootstrap

> Generated from retrospective analysis of vehicle-search, service-search, and job-cards deliveries
> Review status: ⏳ Pending

## Skill Changes

### 1. execute-task.md — Zod pipeline ordering warning
**Target:** `.claude/commands/workflow/execute-task.md`
**Section:** Step 3: Implement → Hard rules (after "Defensive safeParse over throw")
**Add:**
```
- **Zod pipeline ordering** — when using `.transform()` after validators like `.cuid()` or `.uuid()`,
  the transform runs on already-validated output. If you need to transform *before* validation
  (e.g., trimming whitespace or normalising empty strings), use `.preprocess()` or reorder the pipeline.
  An empty string passing through `.transform()` after `.cuid()` will throw, not return a fallback.
```
**Rationale:** This exact bug appeared on vehicle-search (PR #17) and the same pattern recurred conceptually on service-search. Copilot caught it both times — the executing agent should know this upfront.
**Source:** vehicle-search — Copilot review comment #1

### 2. execute-task.md — JSON.parse safety in Zod transforms
**Target:** `.claude/commands/workflow/execute-task.md`
**Section:** Step 3: Implement → Hard rules (after the Zod pipeline ordering rule above)
**Add:**
```
- **JSON.parse in Zod transforms** — never use bare `JSON.parse()` inside a `.transform()` callback.
  If the input is malformed, `JSON.parse` throws before Zod can return a structured error. Wrap in
  try/catch and return a Zod-friendly fallback or use `ctx.addIssue()` in a `.superRefine()` instead.
```
**Rationale:** Job cards (PR #19) had this exact issue — Copilot caught a bare `JSON.parse` in a Zod transform for dynamic line items.
**Source:** job-cards — Copilot review comment #1

### 3. execute-task.md — Multi-tenant write scoping
**Target:** `.claude/commands/workflow/execute-task.md`
**Section:** Step 3: Implement → Hard rules (add near "Handle errors properly")
**Add:**
```
- **Structural tenant isolation on writes** — when performing update/delete operations in a
  multi-tenant system, always include the tenant identifier in the WHERE clause (e.g.,
  `where: { id, workshopId }` not just `where: { id }`). A prior read check does not replace
  a structural guard on the write — race conditions and IDOR bypasses are possible between
  the read and write.
```
**Rationale:** Job cards (PR #19) had `where: { id }` on several mutations after a separate existence check. Copilot correctly flagged that the structural guard on the write itself was missing.
**Source:** job-cards — Copilot review comment #5

### 4. senior-frontend-engineer.md — Debounce stale closure warning
**Target:** `.claude/agents/senior-frontend-engineer.md`
**Section:** Rules & Guardrails or Technical Expertise
**Add:**
```
- **Debounce + URL state — stale closure trap:** When implementing debounced search/filter with
  URL state synchronisation, use a `useRef` to capture the latest dependent values. A plain closure
  over component state inside `setTimeout` will capture stale values when props or co-dependent
  state changes between the debounce delay and the callback firing.
```
**Rationale:** Vehicle-search (PR #17) had a stale closure where `customerId` was captured at debounce start but changed before the timeout fired. Copilot caught it. This is a common React pattern that agents should know.
**Source:** vehicle-search — Copilot review comment #2

### 5. senior-frontend-engineer.md — Schema/UI boundary mismatch
**Target:** `.claude/agents/senior-frontend-engineer.md`
**Section:** Rules & Guardrails
**Add:**
```
- **Schema/UI boundary alignment:** When a Zod schema uses `.positive()` or `.min(1)`, the
  corresponding form input must not allow the rejected value (e.g., don't set `min={0}` on an
  input validated with `.positive()`). Mismatches between schema validation and UI constraints
  confuse users — the form appears to accept a value that the server rejects.
```
**Rationale:** Job cards (PR #19) had a mileage field with `.positive()` in Zod but `min={0}` on the HTML input. Copilot caught the mismatch.
**Source:** job-cards — Copilot review comment #2

### 6. senior-backend-engineer.md — Empty string filter handling
**Target:** `.claude/agents/senior-backend-engineer.md`
**Section:** Rules & Guardrails
**Add:**
```
- **Empty string vs null in filters:** When checking filter values, remember that `!= null` is true
  for empty strings (`""`). If your UI shows a "Clear filters" button based on `!= null`, an empty
  string selection will show the button even though no real filter is applied. Use explicit checks:
  `value != null && value !== ""` or normalise empty strings to `null` at the boundary.
```
**Rationale:** Job cards (PR #19) had a "Clear filters" button that appeared when the filter dropdown was set to an empty string option. Copilot caught it.
**Source:** job-cards — Copilot review comment #3

## Config Changes

### 7. Increase maxParallelTasks consideration
**Target:** `.artery/config.json` → `execution.maxParallelTasks`
**Current:** 3
**Consider:** 4 for studio-mode features with 15+ tasks
**Rationale:** Job cards had 17 tasks across 6 waves. With `maxParallelTasks=3` and sub-wave batching, larger waves required sequential sub-waves, adding idle time. On capable hardware (Mac Mini with good specs), 4 parallel agents is feasible.
**Trade-off:** Higher memory/CPU pressure during execution. Monitor before committing.
**Source:** job-cards — wave execution analysis

## Convention Changes

None this cycle — the existing CLAUDE.md conventions are solid. The issues found were agent-level knowledge gaps, not convention gaps.

## Summary

| # | Priority | Target | Issue |
|---|----------|--------|-------|
| 1 | 🔴 Recurring | execute-task.md | Zod pipeline ordering |
| 2 | 🟡 High-impact | execute-task.md | JSON.parse in Zod transforms |
| 3 | 🟡 High-impact | execute-task.md | Multi-tenant write scoping |
| 4 | 🔴 Recurring | senior-frontend-engineer.md | Debounce stale closure |
| 5 | 🟢 Preventive | senior-frontend-engineer.md | Schema/UI boundary mismatch |
| 6 | 🟢 Preventive | senior-backend-engineer.md | Empty string filter handling |
| 7 | 🟢 Consideration | config.json | maxParallelTasks bump |
