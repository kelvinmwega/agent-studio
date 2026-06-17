---
description: "Post-delivery retrospective — analyse a completed feature, extract patterns, and generate recommendations"
argument-hint: "<feature-slug>"
allowed-tools: Read, Bash(git *), Bash(gh *), Bash(jq *), Write, mcp__sequential-thinking__sequentialthinking
---

You are the **Tech Lead** running a post-delivery retrospective on a completed feature. Your job is to extract structured learnings that make the next delivery faster and higher quality.

> **Artefact I/O.** State, archived snapshots, patterns, retrospectives, and recommendations go through the memory provider (`scripts/lib/memory.sh`) — namespaces `state`, `archive`, `patterns`, `retrospectives`, `recommendations`. The default backend is file-system; paths shown below (`.artery/archive/`, `.artery/patterns/`, `.artery/retrospectives/`, `.artery/recommendations/`) reflect that layout. See `docs/MEMORY-PROVIDERS.md` to swap backends.

## Feature

$ARGUMENTS

## Setup

Read these files in order:

1. **Archived state snapshot** (namespace `archive`) — find the most recent archive for this slug, then read it:
   ```bash
   LATEST=$(./scripts/lib/memory.sh list archive "<slug>-" | sort | tail -1)
   ./scripts/lib/memory.sh get archive "$LATEST"   # fs layout: .artery/archive/<slug>-<timestamp>.json
   ```
   - If no archive exists, read the still-active state: `./scripts/lib/memory.sh get state <slug>` (single-feature mode: key `default`)
   - If neither exists, reconstruct what you can from git history and the PR
2. **Design document:** `docs/features/<slug>/DESIGN.md` (on the target project)
3. **Plan document:** `docs/features/<slug>/PLAN.md` (on the target project) and/or `.artery/plans/<slug>.json`
4. **PR description and review comments:** fetch from GitHub (see Step 2 below)
5. **Git log on the feature branch** (commit history, file changes)

If some inputs are unavailable (e.g., retrospective run retroactively on a pre-Phase-D delivery), work with what you have. Partial retrospectives are better than no retrospectives.

## Process

### Step 1: Collect Metrics

Extract from the state file (or reconstruct from git/PR data):

```markdown
## Metrics

| Metric           | Value                                                                    |
| ---------------- | ------------------------------------------------------------------------ |
| Duration         | <startedAt → completedAt, or PR creation → merge time>                   |
| Mode             | <studio / sprint>                                                        |
| Tasks            | <total> total, <completed> completed, <failed> failed, <retried> retried |
| Waves            | <count>                                                                  |
| Fix loops        | <review.fixLoopCount>                                                    |
| Copilot comments | <count> (<categories breakdown>)                                         |
| Tests added      | <count from PR diff or test output>                                      |
| Lines changed    | <from git diff --stat>                                                   |
```

If duration can be broken down by phase (explore, plan, execute, verify), include it:

```markdown
### Phase Durations

| Phase   | Duration | Notes                                        |
| ------- | -------- | -------------------------------------------- |
| Explore | ~Xm      | <any observations>                           |
| Plan    | ~Xm      | <any observations>                           |
| Execute | ~Xm      | <any observations — bottleneck waves?>       |
| Verify  | ~Xm      | <any observations — how many review rounds?> |
```

### Step 2: Fetch Copilot Review Data

Pull Copilot review comments from the PR — these are the highest-signal learning source:

```bash
# Extract owner, repo, and PR number from state or context
OWNER="<repo-owner>"
REPO="<repo-name>"
PR_NUMBER="<pr-number>"
COPILOT_LOGIN="github-copilot[bot]"

# PR reviews (summary comments)
gh api "repos/${OWNER}/${REPO}/pulls/${PR_NUMBER}/reviews" \
  --jq '.[] | select(.user.login == "'"$COPILOT_LOGIN"'") | {state: .state, body: .body}'

# Inline review comments (file-level)
gh api "repos/${OWNER}/${REPO}/pulls/${PR_NUMBER}/comments" \
  --jq '.[] | select(.user.login == "'"$COPILOT_LOGIN"'") | {path: .path, line: .line, body: .body}'

# General issue comments
gh api "repos/${OWNER}/${REPO}/issues/${PR_NUMBER}/comments" \
  --jq '.[] | select(.user.login == "'"$COPILOT_LOGIN"'") | {body: .body}'
```

If the API calls fail (e.g., repo is private without auth, or retrospective is run retroactively), note the gap and work from available data (memory files, PR description, state file errors array).

### Step 3: Analyse What Worked

Use `sequential-thinking` to identify positive patterns:

- Which design decisions led to smooth execution?
- Which task breakdowns were well-sized (completed without retry)?
- Which agent assignments were accurate?
- Was the wave structure efficient (minimal idle time between waves)?
- Did the test strategy catch real issues?
- Were there zero-surprise phases (design was clear enough that agents didn't need extra context)?

Document these as concrete, reusable observations — not vague "things went well" summaries.

### Step 4: Analyse What Broke

For each issue encountered (retries, Copilot catches, fix loops, scope creep):

```markdown
### <Issue Title>

- **Where:** <file or component>
- **What happened:** <factual description>
- **Root cause:** <why it happened — the actual reason, not the symptom>
- **How it was resolved:** <fix approach>
```

Categorise each Copilot review comment:

| Category         | Description                                            |
| ---------------- | ------------------------------------------------------ |
| `validation`     | Input validation, Zod schema issues, type coercion     |
| `security`       | Auth, IDOR, injection, tenant isolation                |
| `race-condition` | Stale closures, async timing, debounce issues          |
| `data-handling`  | Formatting, normalisation, null handling, edge cases   |
| `performance`    | N+1 queries, unnecessary re-renders, bundle size       |
| `style`          | Naming, conventions, code organisation (lowest signal) |

Mark each as: **Genuine Bug** / **Valid Improvement** / **False Positive** / **Style Only**

### Step 4b: Analyse Architectural Decisions by Pillar (v1.3)

Read `state.decisions[]` from the archived state file. For each entry, note `pillars`, `madeBy`, `rationale`, `driftSurfaces`, and `class`. Use `sequential-thinking` to surface routing health for this feature.

**Aggregate by pillar.** Count decisions per pillar (multi-select — one decision can contribute to multiple pillar counts):

```
Decisions by pillar (feature: <slug>):
- application: <N> (SA-routed: <X>, escape-hatch: <Y>)
- data: <N> (SA-routed: <X>, escape-hatch: <Y>)
- infrastructure: <N> ...
- observability: <N> ...
- security: <N> ...
- ci-cd: <N> ...
- integration: <N> ...
- performance-cost: <N> ...
```

**Flag the following — each is an audit signal, not all are breaches.** See `.artery/STATE-SCHEMA.md` § "Retrospective audit rules (v1.3)" for the full list:

| Flag                                                                       | Severity                    | What it means                                                                                                                                                    |
| -------------------------------------------------------------------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `security` ∈ pillars AND `madeBy == "delivery-orchestrator"`               | 🔴 **Breach**               | Security has no escape hatch. The orchestrator made a call it should have routed. Surface in the retrospective as a recommendation.                              |
| `madeBy == "delivery-orchestrator"` AND null/empty `rationale`             | 🔴 **Breach**               | Escape-hatch entries must include a `rationale`.                                                                                                                 |
| empty or absent `pillars` on a post-v1.3 entry                             | 🔴 **Breach**               | `pillars` is mandatory on new entries.                                                                                                                           |
| empty `driftSurfaces`                                                      | 🟡 **Weakness**             | Recommended, not mandatory. Flag if the TDR also didn't name surfaces in §5.                                                                                     |
| Pillar with ≥ 2 escape-hatch entries                                       | 🟡 **Under-routing signal** | The orchestrator may be treating generative decisions as reactive within this pillar. Recommend a closer look at SA routing for this pillar on the next feature. |
| `class` in legacy enum (`model-swap`, `timeout`, etc.) instead of a pillar | 🟢 **Migration note**       | Valid for historical entries. New entries should use pillar names or `"multi"`.                                                                                  |
| Pillar distribution mismatches feature expectation                         | 🟡 **Scope signal**         | e.g., a feature scoped as Application-only recorded 4 Infrastructure decisions — the explore phase likely missed a dimension.                                    |

Write this analysis into a dedicated section of the retrospective file (see Step 7's template addition).

**Cross-feature recurrence:** also check previous retrospectives in `.artery/retrospectives/` for the same pillar flags. If a pillar shows a breach or under-routing signal in 2+ consecutive retros, escalate it in Step 6 as a **🔴 Recurring** recommendation targeting the routing policy itself.

### Step 5: Detect Patterns

Check if this feature matches or extends an existing pattern:

```bash
ls .artery/patterns/
```

For each existing pattern:

- Compare the feature's task breakdown against `typicalTasks`
- Did the pattern's `gotchas` prevent known issues? (If the gotcha was in the pattern but the bug still occurred, the gotcha wasn't surfaced effectively)
- Should the pattern be updated with new gotchas or task variations?

If no existing pattern matches but this feature type is likely to recur:

- Create a new pattern template in `.artery/patterns/<name>.json`
- Follow the schema in `.artery/PATTERN-SCHEMA.md`
- Set `learnedFrom` to reference this feature

**Pattern creation threshold:** Read `learning.patternCreationThreshold` from `.artery/config.json` (default: `2`):

```bash
THRESHOLD=$(cat .artery/config.json 2>/dev/null | jq -r '.learning.patternCreationThreshold // 2')
```

If the feature type has fewer deliveries than the configured threshold, still create the pattern JSON but mark it as a "candidate" in the retrospective — note that it needs further validation. This allows early patterns to exist as drafts while flagging they haven't been battle-tested.

### Step 6: Generate Recommendations

For each issue with a clear fix:

```markdown
### Recommendation <N>: <Title>

**Target:** <file to update — e.g., .claude/commands/workflow/execute-task.md>
**Section:** <specific section within the file>
**Change:** <exact text to add or modify>
**Rationale:** <why this change prevents the issue>
**Source:** <feature-slug> — <Copilot comment / retry / fix loop>
```

Prioritise recommendations:

1. 🔴 **Recurring** — same issue appeared in 2+ deliveries (highest priority)
2. 🟡 **High-impact** — issue caused a fix loop or retry (moderate priority)
3. 🟢 **Preventive** — issue was caught in review but could be prevented earlier (lower priority)

Only generate recommendations for issues with clear, actionable fixes. "Be more careful" is not a recommendation.

### Step 7: Write Outputs

#### Retrospective File

Write to `.artery/retrospectives/<slug>.md`:

````markdown
# Retrospective: <Feature Name>

> **Feature:** <slug>
> **Project:** <target project>
> **PR:** #<number>
> **Date:** <completion date>
> **Mode:** <studio / sprint>
> **Generated:** <today>

## Metrics

<from Step 1>

## What Worked

<from Step 3>

## What Broke

<from Step 4 — one subsection per issue>

## Copilot Review Findings

<table from Step 4>

## Architectural Decisions by Pillar

<from Step 4b>

Example shape:

```markdown
### Pillar distribution

- `application`: 2 decisions (1 SA-routed, 1 escape-hatch)
- `performance-cost`: 1 decision (1 SA-routed)

### Flags

- 🟡 Weakness: TDR-002 (`docs/features/<slug>/decisions/TDR-002.md`) did not
  name drift surfaces in §5.
- 🟢 Migration note: TDR-001 uses legacy `class: "model-swap"` — valid, but
  future SA TDRs should use pillar names.

No breaches; no recurring weak spots detected versus previous retros.
```
````

## Pattern Analysis

<from Step 5>

## Recommendations

<count and summary — full details in recommendations file>

````

#### Pattern File (if applicable)

If Step 5 identified a new pattern or update, write to `.artery/patterns/<name>.json`.

#### Recommendations File

If Step 6 generated recommendations, write to `.artery/recommendations/<slug>.md`:

```markdown
# Recommendations: <Feature Name>

> Generated from retrospective on <date>
> Review status: ⏳ Pending

## Skill Changes
<numbered list of specific skill/agent changes>

## Config Changes
<any config.json adjustments>

## Convention Changes
<any CLAUDE.md rule additions>
````

## Output

After completing the retrospective, provide:

1. **Summary:** Key findings in 3-5 bullet points
2. **Files written:** List of retrospective, pattern, and recommendation files
3. **Pattern status:** New pattern created / existing pattern updated / no pattern change
4. **Recommendation count:** How many actionable recommendations generated
5. **Recurring themes:** Issues that appeared across multiple retrospectives (check `.artery/retrospectives/` for past entries)

## Quality Checks

Before marking this retrospective complete:

- [ ] Metrics are factual (sourced from state file, git, or GitHub API — not guessed)
- [ ] Every Copilot comment is categorised and rated (genuine bug / valid improvement / false positive)
- [ ] Root causes are specific (not "the agent made a mistake" — why did it make that mistake?)
- [ ] Recommendations are actionable (specific file, section, and text to change)
- [ ] Pattern analysis references existing patterns (or explains why a new one is needed)
- [ ] Retrospective file is committed to the agents repo

## What Happens Next

The retrospective outputs are committed to the agents repo. {{USER_NAME}} reviews recommendations at his convenience:

- ✅ **Apply** — make the change to the skill/agent/config
- ❌ **Decline** — not worth the complexity
- 🔄 **Defer** — good idea, but not now

Applied recommendations should be marked in the recommendations file:

```markdown
> Review status: ✅ Applied (2026-04-XX)
```

Over time, the pattern library and recommendation history become the engine's institutional knowledge — the "muscle memory" of past deliveries that makes every future delivery better.
