---
description: "Resume an interrupted workflow — read state, determine next action, continue"
argument-hint: "<feature-slug (optional — reads current state if omitted)>"
allowed-tools: Read, Write, Bash(git *), Bash(gh *), Bash(jq *), mcp__sequential-thinking__sequentialthinking
---

You are the **Delivery Orchestrator** resuming an orchestrated workflow. Read the current state and determine what needs to happen next.

## Context

$ARGUMENTS

## Process

### Step 1: Load State

State I/O goes through the **memory provider** (`scripts/lib/memory.sh`), not direct file reads. This keeps skills portable across backends — file system today; SQLite/Redis/Postgres in future. The `state` namespace stores one entry per feature slug.

Read the orchestration config first (config is a static file, not a memory artefact):

```bash
cat .artery/config.json
```

Then locate and read the state via the memory helper:

```bash
# Extract slug from arguments (first argument, if any)
SLUG="$(echo "$ARGUMENTS" | awk '{print $1}')"

# Determine state-loading strategy based on config
MULTI_FEATURE=$(cat .artery/config.json | jq -r '.stateManagement.multiFeature // false')

if [ "$MULTI_FEATURE" = "true" ]; then
  if [ -n "$SLUG" ]; then
    # Slug provided — read that specific state entry
    ./scripts/lib/memory.sh get state "$SLUG" 2>/dev/null || echo "NO_STATE_FILE"
  else
    # No slug — discover active features by listing the state namespace
    SLUGS=$(./scripts/lib/memory.sh list state 2>/dev/null)
    SLUG_COUNT=$(echo "$SLUGS" | grep -c . || echo 0)
    if [ "$SLUG_COUNT" -eq 0 ]; then
      echo "NO_ACTIVE_FEATURES"
    elif [ "$SLUG_COUNT" -eq 1 ]; then
      # Exactly one active feature — auto-select it
      SLUG="$SLUGS"
      echo "Auto-selected feature: $SLUG"
      ./scripts/lib/memory.sh get state "$SLUG"
    else
      # Multiple active features — list them and ask
      echo "Multiple active features:"
      echo "$SLUGS" | sed 's/^/  - /'
      echo "SLUG_REQUIRED"
    fi
  fi
else
  # Single-feature (legacy) mode — the state file is .artery/state.json. The
  # provider maps the sentinel key 'default' to that file (multi-feature slugs
  # map to .artery/state-<slug>.json), so both modes share one access path and
  # agree with the orchestrator's direct reads.
  ./scripts/lib/memory.sh get state default 2>/dev/null || echo "NO_STATE_FILE"
fi
```

If no state file exists:

- Check if a feature slug was provided
- Look for a plan: `./scripts/lib/memory.sh get plans <slug>` (file-system layout: `.artery/plans/<slug>.json`)
- If a plan exists but no state, this is a fresh start — initialise state from the plan
- If neither exists and no slug was provided, report "No active workflow found" and list any active features
- If a brief or feature description was provided (not just a slug), treat this as a **new feature** brief and follow the orchestration initialisation flow (don't create state here; the orchestrator owns initialisation)

### Step 2: Assess Current Phase

Based on `state.phase`, determine the situation:

#### `explore`

- Check if `docs/features/<slug>/DESIGN.md` exists
- If it exists and has content → design is written, awaiting approval
- If approved (`approvals.design.approved = true`) → transition to `plan`
- If not approved → report status and wait for {{USER_NAME}}'s review

#### `plan`

- Check if `docs/features/<slug>/PLAN.md` and `.artery/plans/<slug>.json` exist
- If they exist → plan is written, awaiting approval
- If approved (`approvals.plan.approved = true`) → transition to `execute`
- If not approved → report status and wait for {{USER_NAME}}'s review

#### `execute`

- Read the task list from state
- Identify:
  - **Completed tasks:** `status = "complete"`
  - **Running tasks:** `status = "running"` (check if they're actually still running or stale — see Stale Task Detection below)
  - **Failed tasks:** `status = "failed"` — check attempts vs maxRetries
  - **Pending tasks:** `status = "pending"` — check if dependencies are met
  - **Blocked tasks:** `status = "blocked"` — needs human intervention
- Determine the current wave and what can be executed next
- If all tasks complete → transition to `verify`

**Stale Task Detection:** A task with `status = "running"` but no active agent is stale. Indicators:

- The task's `startedAt` is more than `config.stateManagement.staleTaskTimeoutMinutes` (default: 60) ago
- No agent process is running (session was interrupted)

For stale tasks:

1. Check for uncommitted changes in the task's worktree (if applicable):
   ```bash
   WORKTREE_PATH="../project-worktrees/<task-id>"
   if [ -d "$WORKTREE_PATH" ]; then
     cd "$WORKTREE_PATH" && git status --porcelain
   fi
   ```
2. If clean → reset to `pending` (agent died before starting meaningful work)
3. If dirty → report to {{USER_NAME}} with options: commit partial work, discard and re-run, or manual recovery

#### `verify`

- Check review results
- If `review.specCompliance = "pass"` AND `review.codeQuality = "pass"` → create PR, await final approval
- If issues found:
  - Check `review.fixLoopCount` against `config.stateManagement.maxFixLoops` (default: 2)
  - If under limit → create fix tasks, increment `review.fixLoopCount`, transition to `execute`
  - If at/over limit → **escalate to {{USER_NAME}}** instead of looping again ("Same issues recurring after <N> fix attempts")
- If PR exists and approved → transition to `complete`

#### `complete`

- **Clean up worktrees** (see Worktree Cleanup below)
- Archive state to `.artery/archive/<slug>-<timestamp>.json`
- Report completion summary

#### `blocked`

- Report what's blocked and why
- List the errors from `state.errors`
- Suggest resolution options
- Wait for human intervention

### Step 3: Update State

After determining the next action, update the state via the memory helper. The provider implementation (file-system, SQLite, Redis, Postgres) handles atomic writes; skills don't have to worry about temp-file-and-rename gymnastics.

```bash
# Multi-feature mode: KEY is the feature slug → .artery/state-<slug>.json
# Single-feature (legacy) mode: KEY is the sentinel 'default' → .artery/state.json
KEY="<slug-or-default>"

cat <<'EOF' | ./scripts/lib/memory.sh put state "$KEY"
{ ... updated state JSON ... }
EOF
```

For backup before destructive edits (e.g. recovery from corrupted state):

```bash
./scripts/lib/memory.sh get state "$KEY" > /tmp/state-backup-${KEY}-$(date +%s).json
```

### Step 4: Report & Route

Produce a clear status report:

```markdown
## Workflow Status: <Feature Name>

**Phase:** <current phase>
**Mode:** <studio/sprint>
**Progress:** <N/M tasks complete> (<percentage>%)

### Current Wave: <N>

| Task     | Agent                    | Status      | Notes               |
| -------- | ------------------------ | ----------- | ------------------- |
| task-001 | senior-backend-engineer  | ✅ Complete | Committed abc1234   |
| task-002 | senior-frontend-engineer | 🔄 Running  | Started 5 min ago   |
| task-003 | senior-frontend-engineer | ⏳ Pending  | Waiting on task-001 |

### Next Action

<What needs to happen next — specific skill invocation or human action>

### Blockers

<Any issues preventing progress>
```

## Worktree Cleanup

After each wave completes (all tasks in the wave are `status: "complete"`), merge their work back and clean up:

```bash
# Read the configured worktree root
WORKTREE_ROOT=$(cat .artery/config.json | jq -r '.paths.worktrees // "../project-worktrees/"')
FEATURE_BRANCH=$(cat <state-file> | jq -r '.featureBranch')

cd <targetProjectPath>
git checkout "$FEATURE_BRANCH"

MERGE_CONFLICT=0
MERGED_TASKS=""

# 1. Merge-back: cherry-pick commits from each worktree (task-id order)
for TASK_ID in <completed-task-ids-in-wave>; do
  WORKTREE_PATH="${WORKTREE_ROOT}/${TASK_ID}"
  if [ -d "$WORKTREE_PATH" ]; then
    COMMITS=$(cd "$WORKTREE_PATH" && git log "${FEATURE_BRANCH}"..HEAD --format='%H' --reverse 2>/dev/null)
    TASK_OK=1
    for COMMIT in $COMMITS; do
      git cherry-pick "$COMMIT" || {
        echo "MERGE_CONFLICT: task $TASK_ID commit $COMMIT"
        git cherry-pick --abort
        MERGE_CONFLICT=1
        TASK_OK=0
        break
      }
    done
    # On conflict, stop the entire wave merge-back — don't continue to other tasks
    if [ "$MERGE_CONFLICT" -eq 1 ]; then
      echo "Stopping merge-back — conflict in task $TASK_ID. Escalating."
      break
    fi
    if [ "$TASK_OK" -eq 1 ]; then
      MERGED_TASKS="$MERGED_TASKS $TASK_ID"
    fi
  fi
done

# 2. Only remove worktrees for successfully merged tasks
# If a conflict occurred, keep ALL remaining worktrees (they contain the only copy of unmerged work)
if [ "$MERGE_CONFLICT" -eq 0 ]; then
  for TASK_ID in $MERGED_TASKS; do
    WORKTREE_PATH="${WORKTREE_ROOT}/${TASK_ID}"
    if git worktree list --porcelain | grep -qF "worktree ${WORKTREE_PATH}"; then
      git worktree remove --force "${WORKTREE_PATH}"
    fi
    git branch -D "worktree-${TASK_ID}" 2>/dev/null || true
  done
  git worktree prune
else
  echo "Worktrees preserved — resolve conflict before cleanup."
  # Report: which tasks merged OK, which conflicted, which are pending
fi
```

**Important:** Only clean up worktrees for _completed and successfully merged_ tasks. Never remove a worktree that has unmerged work — it may be the only copy.

**Merge-back order:** Cherry-pick in task-id order for determinism. On conflict, _stop the entire wave merge-back_ and escalate — don't continue cherry-picking subsequent tasks (their base may be wrong).

Do worktree merge-back + cleanup:

- After each wave completes (before starting the next wave)
- During the `complete` phase (final cleanup for any remaining worktrees)
- When resuming a workflow that has stale `running` tasks (the agent session is gone but the worktree remains)

To detect stale worktrees from dead agent sessions:

```bash
# If a task is marked 'running' but has no active process, it's stale
# Check if the worktree has uncommitted changes before removing
WORKTREE_PATH="${WORKTREE_ROOT}/<task-id>"
if [ -d "$WORKTREE_PATH" ]; then
  cd "$WORKTREE_PATH" && git status --porcelain
  # If clean — safe to remove (agent died before starting)
  # If dirty — the agent died mid-work; report to {{USER_NAME}} for manual recovery
fi
```

## State Initialisation (Fresh Start)

If creating state from a plan (illustrative template — `//` comments and `<placeholders>` mean it is not valid JSON as-is; substitute values and drop comments when writing the real file):

<!-- prettier-ignore -->
```jsonc
{
  "version": 1,
  "feature": "<from plan>",
  "slug": "<from plan>",
  "brief": "<from design doc>",
  "mode": "<from config — studio or sprint>",

  // Target project + paths (from the plan / orchestrator context — STATE-SCHEMA v1.3)
  "targetProject": "<from plan>",
  "targetProjectPath": "<absolute path to the target project>",
  "agentsRepoPath": "<absolute path to this agents repo — where .artery/config.json lives>",
  "featureBranch": "feat/<slug>",

  // Discovery Brief path — auto-detect at docs/intake/<slug>/DISCOVERY-BRIEF.md in the
  // target project, else null (legacy / direct feature work). (v1.2)
  "discoveryBrief": "<path or null>",

  "phase": "execute",
  "startedAt": "<UTC ISO 8601 — date -u +%Y-%m-%dT%H:%M:%SZ>",
  "updatedAt": "<UTC ISO 8601 — date -u +%Y-%m-%dT%H:%M:%SZ>",
  "approvals": {
    "design": {
      "approved": true,
      "approvedAt": "<UTC ISO 8601 — date -u +%Y-%m-%dT%H:%M:%SZ>"
    },
    "plan": {
      "approved": true,
      "approvedAt": "<UTC ISO 8601 — date -u +%Y-%m-%dT%H:%M:%SZ>"
    },
    "pr": { "approved": false }
  },
  "plan": {
    "totalTasks": "<from plan>",
    "waves": "<from plan>",
    "currentWave": 1
  },
  "tasks": "<copy from plan with status: pending>",
  "review": {
    "specCompliance": null,
    "codeQuality": null,
    "issuesFound": [],
    "fixLoopCount": 0,
    "prNumber": null
  },
  "errors": [],

  // Architectural decisions recorded during delivery (v1.1, extended v1.3). Empty is valid.
  "decisions": []
}
```

## Output

- Current workflow status (phase, progress, blockers)
- Updated state file (if any transitions occurred)
- Clear next action recommendation
- If workflow is complete: final summary with PR link

## Failure Protocol

If the state file is corrupted or inconsistent:

1. Report the inconsistency
2. Do NOT auto-fix — state corruption means something unexpected happened
3. Suggest: "Review the state file manually or re-initialise from the plan"
4. Back up the corrupted state: `./scripts/lib/memory.sh get state <slug> > .artery/state-${slug}.corrupted.json` (file-system layout shown; the helper copies regardless of backend)
