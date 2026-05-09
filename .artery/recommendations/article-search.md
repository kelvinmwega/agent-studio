# Recommendations: Article Search & Discovery

> **Feature:** article-search
> **Project:** newspulse
> **Date:** 2026-04-11
> **Source:** Post-delivery retrospective

---

## 1. Fix worktree delegation in sub-agent sandbox

**Priority:** Critical
**Scope:** Orchestration infrastructure (`{{REPO_HANDLE}}`)

**Problem:** All Wave 1 sub-agents failed with Read/Bash permission denied errors when accessing worktree file paths. The orchestrator executed all 13 tasks (11 + 2 fixes) directly, eliminating all planned parallelism.

**Action:**

- Root-cause the permission errors: check whether the agent harness restricts file access to the primary working directory only, or whether worktree paths fail path resolution
- Test with a minimal reproduction: create a worktree, spawn a sub-agent, attempt a Read on a file in the worktree
- If the harness restricts paths, investigate the `additionalWorkingDirectories` config or equivalent mechanism to whitelist worktree paths
- Document the fix and add a smoke test to the orchestrator's pre-flight checks

**Impact:** Without worktree delegation, Studio mode offers no parallelism advantage over sequential execution. This undermines the entire wave-based task decomposition strategy.

---

## 2. Enforce a maximum AC count per task in task-breakdown

**Priority:** High
**Scope:** `workflow:task-breakdown` skill

**Problem:** Task-007 (SearchOverlay) had 24 acceptance criteria at "L" complexity. Two accessibility ACs (focus trap, arrow-key navigation) were missed during implementation, requiring a fix wave.

**Action:**

- Add a hard rule to the task-breakdown skill: any task with >15 acceptance criteria must be split
- For overlay/modal components specifically, recommend splitting into: (a) layout + core interactions, (b) state + data flow, (c) accessibility + keyboard navigation
- Update the complexity rubric: "L" should be reserved for tasks with 10-15 ACs; anything beyond 15 should be split into multiple "M" tasks

**Impact:** Reduces the risk of dropped ACs in dense tasks. The verify phase catches these gaps, but fix waves add latency and break the clean wave structure.

---

## 3. Add library version verification to execute-task

**Priority:** Medium
**Scope:** `workflow:execute-task` skill

**Problem:** The agent used Fuse.js v6 import syntax (`Fuse.IFuseOptions`) for the installed v7 package. The TypeScript error was caught during execution, but wasted a debugging cycle.

**Action:**

- Before using any third-party API in a task, the executing agent should run `npm ls <package>` to confirm the installed major version
- If the version is uncertain, grep the package's type definitions for the specific export name before using it
- Add this as a step in the execute-task pre-flight: "For tasks that introduce or depend on a new dependency, verify the installed version and confirm the import path from the package's type definitions"

**Impact:** Prevents version-specific API surface errors. This class of bug (stale training data for library APIs) will recur across all libraries that have had major version changes.

---

## 4. Add a dedicated accessibility verification sub-pass

**Priority:** Medium
**Scope:** `workflow:verify-spec` skill

**Problem:** The spec-compliance pass checked AC32 and AC34 line-by-line but the initial implementation had the ARIA attributes without the corresponding behaviour (focus trap logic, keydown handler for arrow keys). The verify phase correctly caught this, but only because it was thorough — a less careful pass might have marked "role=dialog present" as sufficient.

**Action:**

- In the verify-spec skill, add a dedicated a11y sub-pass after the line-by-line AC check
- The a11y sub-pass should specifically look for:
  - Focus trap: verify there is a `keydown` listener that handles Tab wrapping, not just `role="dialog"`
  - Keyboard navigation: verify arrow-key handlers exist on list/result containers, not just `tabIndex`
  - ARIA live regions: verify dynamic content updates have `aria-live` where appropriate
- This sub-pass should read the component source and grep for the behavioural implementation, not just the attribute

**Impact:** Catches "attribute-only" accessibility implementations where the markup is correct but the behaviour is missing.

---

## 5. Update search-with-filtering pattern with client-side gotchas

**Priority:** Low
**Scope:** `.artery/patterns/search-with-filtering.json`

**Problem:** The existing `search-with-filtering` pattern is server-side (Prisma, URL params, cross-tenant guards). This delivery was client-side (Fuse.js, localStorage, static export). The pattern partially matched but most gotchas were not applicable.

**Action:**

- Add a `clientSide` variant section to the pattern, or note that a separate `client-side-search` pattern should be extracted after a second delivery
- Carry forward the following client-side-specific gotchas:
  - Fuse.js v7 uses standalone ESM exports (`IFuseOptions`), not namespace exports (`Fuse.IFuseOptions`)
  - `react-hooks/set-state-in-effect` — reset state in callbacks, not useEffect cleanup
  - localStorage persist effects write back immediately after clear — test assertions must account for this
  - Fuzzy matching test thresholds: use close typos (1-2 edit distance) for threshold 0.4 tests

**Impact:** Prevents the same bugs from recurring in the next client-side search feature. Low priority because a second delivery is needed before pattern extraction is justified.
