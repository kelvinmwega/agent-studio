---
description: "Execute a single task from the plan in isolation — fresh context, implement, test, commit"
argument-hint: "<task-id> from <feature-slug> (e.g., task-001 from vehicle-crud)"
allowed-tools: Read, Write, Bash(git *), Bash(npm *), Bash(npx *), Bash(node *), mcp__context7__resolve-library-id, mcp__context7__get-library-docs, mcp__sequential-thinking__sequentialthinking, mcp__shadcn__search_components, mcp__shadcn__get_component_detail, mcp__aws-docs__search_documentation, mcp__terraform__search
---

You are executing a **single task** from an orchestrated workflow. You have been given fresh context — you know nothing about other tasks except what's in your context envelope. Stay focused on THIS task only.

> **Artefact I/O.** Read your plan via `./scripts/lib/memory.sh get plans <slug>` (file-system layout: `.artery/plans/<slug>.json`). Other engine artefacts (patterns, retrospectives, state) go through the same helper. See `docs/MEMORY-PROVIDERS.md`.

## Task Assignment

$ARGUMENTS

## Process

### Step 1: Load Your Context Envelope

Read the plan file to find your task:

```bash
# If the plan path is known:
cat .artery/plans/<slug>.json
# Or find it:
ls .artery/plans/
```

From the plan, extract:

- Your task's `title`, `acceptanceCriteria`, `inputFiles`, `notes`
- The structured contract fields (plan schema v2): `pillars`, `driftSurfaces`, `adversarialCases`, `gotchas`, `qualityBar` — authoritative inputs, not optional flavour text (see Step 1b)
- The design document path (read it for architectural context)

Read ALL files listed in `inputFiles`. These are your working context — if a file doesn't exist yet, a predecessor task should have created it. Check git log if needed.

Also read:

- `CLAUDE.md` (project constitution — always)
- The design document (read-only reference)

Do NOT read files outside your context envelope unless you discover a genuine dependency. If you need something not listed, note it in your output rather than guessing.

**Verify library APIs:** Before implementing, query `context7` for any library API you will call (Next.js, Prisma, shadcn, NestJS, etc.). Do not rely on training data for API signatures — libraries evolve between model training cuts. Each task runs in fresh context, so re-query even if a prior task in the same feature already looked it up.

### Step 1b: Read the Structured Contract Fields (authoritative)

Plan schema v2 promotes the items engineers consistently miss out of `notes` prose and into first-class task fields. Treat each as a hard input, not optional flavour text:

- **`gotchas: []`** — verbatim "do not regress" items from matched patterns and the design risk register. Each is a real bug from a past delivery. Internalise them before coding — the verify-spec gotcha-regression check (§ Pass 1.5) asserts the diff has not reintroduced any of them.
- **`adversarialCases: []`** — concrete bad-input / edge / failure scenarios you must handle explicitly (and test where testable). Min length 1 for code tasks; ≥3 for tasks parsing external/LLM output.
- **`qualityBar: []`** — non-functional bars (e.g. "P95 < 200ms", "all writes tenant-scoped"). Each becomes an additional acceptance criterion at verify-spec time, so satisfy them now.
- **`driftSurfaces: []`** — files / docs / config this task is the source-of-truth for. If your change amends one, update it in the **same commit** as the code.
- **`pillars: []`** — the architectural pillars this task touches (vocabulary in `.artery/STATE-SCHEMA.md` § Pillars).

**Fallback (legacy plans):** schema-v1 plans have no structured fields and may carry pattern warnings as `⚠️ Pattern gotcha:` prose inside `notes` — read `notes` for those. New plans (v2) carry the fields above; prefer them.

### Step 1c: Worktree & Environment Setup

If you are running inside a **git worktree** (parallel wave execution), set up the environment before coding:

```bash
# 1. Check if you're in a worktree
TOPLEVEL=$(git rev-parse --show-toplevel)
echo "Working in: $TOPLEVEL"
git worktree list

# 2. CRITICAL: Verify you're on the correct branch
# The orchestrator provisions worktrees with the feature branch, but verify:
FEATURE_BRANCH="feat/<feature-slug>"  # from the plan or task context
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
if [ "$CURRENT_BRANCH" != "$FEATURE_BRANCH" ] && ! echo "$CURRENT_BRANCH" | grep -q "^worktree-"; then
  echo "WARNING: Worktree on $CURRENT_BRANCH, expected $FEATURE_BRANCH or worktree-* branch"
  git fetch origin "$FEATURE_BRANCH"
  git reset --hard "origin/$FEATURE_BRANCH"
fi

# 3. Install dependencies (worktrees share .git but NOT node_modules)
if [ ! -d node_modules ]; then
  npm ci
fi

# 4. Generate Prisma client (generated files are NOT shared between worktrees)
if [ -f prisma/schema.prisma ] || compgen -G 'prisma/schema/*.prisma' > /dev/null 2>&1; then
  npx prisma generate
fi
```

**Preferred worktree location:** sibling directory (e.g., `../project-worktrees/task-001`) to avoid glob pollution entirely. This is the default in `.artery/config.json` (`worktreeLocation: "sibling"`).

**Commit behaviour in worktrees:** Commit your work normally. The orchestrator will cherry-pick your commits back to the feature branch after the wave completes. You don't need to merge or push — just commit to your worktree branch and report the commit SHA.

**Important:** Do NOT attempt to `git worktree remove` your own worktree. You're standing in it. The orchestrator handles cleanup after merge-back.

### Step 2: Understand Before You Build

Before writing any code:

1. Re-read the acceptance criteria — these define "done"
2. Identify the exact files you'll create or modify
3. Plan your approach (use `sequential-thinking` for complex tasks)
4. Check `context7` for any library APIs you'll use — don't hallucinate

### Step 3: Implement

Write your code following these hard rules:

- **Follow CLAUDE.md conventions** — TypeScript strict, no `any`, British English, conventional commits, API envelope pattern
- **Check existing patterns** — read nearby files to match the codebase style (imports, naming, directory structure). If the task notes reference a specific file as prior art (e.g., "follow the pattern in AnalyticsDateFilter.tsx"), read it first.
- **One task, one concern** — don't refactor unrelated code, don't add scope, don't "improve" adjacent features
- **Extract testable logic** — prefer pure helper functions over inlining logic in framework components. If the task involves a query builder, validator, or transformation, extract it into a separate `src/lib/` module with its own test file. This is especially important when the framework layer (RSC, Server Actions) lacks a test harness.
- **Handle errors properly** — typed errors, no caught-and-swallowed, proper fallback behaviour
- **Defensive safeParse over throw** — when validating user-controlled input (URL params, form data, external API responses), use Zod `safeParse` with a graceful fallback, not `.parse()` which throws. A malformed shared link should render a default state, not a 500.
- **Add JSDoc/comments** only when the code isn't self-documenting

### Step 4: Test (if `testRequired`)

If this task requires tests:

1. Write tests FIRST if you can (TDD — see `/workflow:tdd` for the full protocol)
2. At minimum, write tests that verify each acceptance criterion
3. Co-locate tests: `feature.ts` → `feature.test.ts`
4. Run the tests and confirm they pass:

```bash
npm test -- --filter <relevant-test-pattern>
# or
npx vitest run <test-file>
```

If the project doesn't have a test runner configured yet, note it — don't install testing infrastructure unless that's your task.

### Step 5: Validate Acceptance Criteria

Walk through each AC from your task definition. For each:

- [ ] **AC:** <criterion>
- **Status:** ✅ Pass / ❌ Fail
- **Evidence:** How you verified it (test output, manual check, file inspection)

ALL acceptance criteria must pass. If one fails, fix it before proceeding. Also confirm each **`qualityBar`** item holds (verify-spec promotes them to ACs) and each **`adversarialCases`** scenario is handled gracefully (rejected or defaulted, never crashing).

### Step 6: Self-Review

Before committing, check:

- [ ] TypeScript compiles without errors (`npx tsc --noEmit` if configured)
- [ ] No `console.log` left in production code
- [ ] No `any` types
- [ ] Imports use path aliases (`@/`) not deep relative paths
- [ ] No commented-out code
- [ ] British English in all user-facing strings and comments
- [ ] File follows existing codebase patterns (check a similar file for reference)

### Step 7: Commit

Create an atomic commit for this task:

```bash
git add <your-changed-files>
git commit -m "<type>(<scope>): <description>

Task: <task-id>
AC: all passing"
```

Rules:

- **Targeted `git add`** — only add files you created or modified for this task. Never `git add -A` (it catches untracked files from other agents/processes)
- Conventional commit format
- Reference the task ID in the commit body
- One commit per task (squash if you had intermediate saves)

## Output

After completing the task, provide:

1. **Summary:** What was built, in 2-3 sentences
2. **Files changed:** List of created/modified files
3. **Acceptance criteria:** Pass/fail status for each AC
4. **Commit SHA:** The commit reference
5. **Concerns:** Anything the reviewer should know (workarounds, TODO items, risks)

## Quality Checks

Before marking this task complete:

- [ ] All acceptance criteria pass with evidence
- [ ] TypeScript compiles cleanly
- [ ] Tests pass (if `testRequired`)
- [ ] Commit is atomic and properly formatted
- [ ] No scope creep — you built what was asked, nothing more
- [ ] No hardcoded secrets, credentials, or environment-specific values

## Worktree Cleanup

If you are running in a worktree, you **cannot remove your own worktree** (you're standing in it). After your task is complete:

1. Commit your work (Step 7)
2. Report the worktree path in your output so the orchestrator can clean it up
3. Do NOT attempt `git worktree remove` on your own worktree

The orchestrator (or `resume` skill) handles worktree cleanup after task completion.

## Failure Protocol

If you cannot complete the task:

1. Document what you attempted and where it failed
2. Commit any partial work with a `wip(<scope>):` prefix
3. Report the failure with:
   - What went wrong
   - What you tried
   - What you think the fix is
   - Whether this is a task problem (bad spec) or an environment problem (missing dependency)

The orchestrator will either retry with error context or escalate to {{USER_NAME}}.
