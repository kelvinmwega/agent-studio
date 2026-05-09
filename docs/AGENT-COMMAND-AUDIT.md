# Agent & Command Audit — 2026-04-12

Audit of `.claude/agents/` and `.claude/commands/` configurations, covering tool alignment, MCP server assignments, orchestration patterns, and improvement opportunities based on agentic SDLC best practices.

## Scope

- 11 agent definitions (8 active, 3 placeholder)
- 15 command/skill definitions (4 categories: git, planning, review, workflow)
- Orchestration config (`.artery/config.json`)
- Pattern library (`.artery/patterns/`)
- 5 completed retrospectives

---

## Fixes Applied

These issues were identified and resolved during the audit:

| File                               | Issue                                                                                                                                                     | Fix                                                                                                                                 |
| ---------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| `commands/workflow/resume.md`      | Body uses `jq` for JSON parsing but `Bash(jq *)` not in `allowed-tools`                                                                                   | Added `Bash(jq *)` to `allowed-tools`                                                                                               |
| `commands/workflow/explore.md`     | Step 4 creates `DESIGN.md` but `Write` not in `allowed-tools`                                                                                             | Added `Write` to `allowed-tools`                                                                                                    |
| `agents/senior-devops-engineer.md` | `shadcn-mcp-server` declared — irrelevant to a DevOps agent                                                                                               | Removed `shadcn-mcp-server`                                                                                                         |
| `agents/tech-lead.md`              | Explicit `tools:` list (26 tools) — the only agent with this field. Acts as a restriction, not a grant — made tech-lead more restricted than other agents | Removed `tools:` field; agent now inherits all built-in tools like every other agent                                                |
| `agents/*.md` (6 agents)           | `Terraform MCP Server` (deprecated) declared alongside the active `terraform` MCP server — redundant and deprecated                                       | Removed `Terraform MCP Server` from tech-lead, senior-devops, studio-director, solutions-architect, senior-frontend, senior-backend |

---

## Observations

### 1. MCP Server Noise

Several agents carry MCP servers that don't align with their responsibilities.

| Agent                      | Questionable Server                                    | Reasoning                                                                    |
| -------------------------- | ------------------------------------------------------ | ---------------------------------------------------------------------------- |
| `senior-backend-engineer`  | `shadcn-mcp-server`                                    | Backend agent doesn't build UI components                                    |
| `senior-frontend-engineer` | `terraform`, `aws-knowledge-mcp`, `AWS API MCP Server` | Frontend agent doesn't write IaC or manage AWS resources                     |
| `product-manager`          | `playwright`                                           | PM writes specs, not browser tests                                           |
| `solutions-architect`      | `shadcn-mcp-server`                                    | SA designs systems, doesn't pick component variants                          |
| `studio-director`          | `shadcn-mcp-server`, `terraform`                       | Orchestrator delegates to specialists — doesn't need domain-specific servers |
| `fullstack-mern-engineer`  | `terraform`                                            | MERN engineer works across frontend/backend, not infrastructure              |

**Recommendation:** Strip each agent to only the MCP servers it actually uses. Unused servers add cognitive noise and may cause unnecessary MCP connection overhead.

**Counter-argument:** Some overlap is intentional for context (e.g., frontend understanding deployment topology). If so, add inline comments to agent files explaining why non-obvious servers are included.

### 2. ~~Deprecated Terraform MCP Server~~ (Resolved)

The deprecated `Terraform MCP Server` has been removed from all 6 agents that referenced it. The non-deprecated `terraform` MCP server remains as the canonical Terraform tooling source.

### 3. `permissionMode: bypassPermissions` on All Agents

Every active agent has `permissionMode: bypassPermissions`. This is appropriate for the orchestrator (Studio Director) and the Tech Lead (architectural oversight), but gives executing engineers (frontend, backend, devops, fullstack) unrestricted access to destructive operations.

**Risk:** An engineer agent could force-push, delete branches, or overwrite files without a confirmation gate.

**Recommendation:** Consider scoped permission modes for engineer agents. At minimum, document the rationale for the current blanket bypass — is it a deliberate trade-off for flow speed, or inherited from initial setup?

### 4. Agent Memory Field Inconsistency

| Memory Type | Agents                                                                                                        |
| ----------- | ------------------------------------------------------------------------------------------------------------- |
| `project`   | senior-frontend, senior-backend, senior-devops, fullstack-mern, tech-lead                                     |
| `user`      | solutions-architect, studio-director, product-manager, head-of-growth, financial-controller, legal-compliance |

The split makes intuitive sense (implementation agents track project state; advisory agents track user preferences), but it's not documented. Future agent additions may not follow this convention without guidance.

**Recommendation:** Add a brief note to `CLAUDE.md` under the agent roster explaining the memory assignment rationale.

### 5. Placeholder Agents Lack Structure

Financial Controller, Legal Compliance Advisor, and Head of Growth have minimal frontmatter:

```yaml
model: claude-opus-4-6
# No mcpServers, no permissionMode, no memory (or just memory: user)
```

When activated, structural decisions (which MCP servers, which permission mode, which memory type) will need to be made from scratch.

**Recommendation:** Add skeleton `mcpServers` and `permissionMode` fields to placeholder agents now, based on anticipated needs. For example:

- Financial Controller: `sequential-thinking` (complex calculations), `filesystem` (reading spreadsheets/CSVs)
- Legal Compliance: `sequential-thinking` (regulatory analysis), `filesystem` (reading policy docs)
- Head of Growth: `sequential-thinking`, `playwright` (competitor analysis, screenshot capture)

---

## Improvement Opportunities

### A. Automate File-Write Conflict Detection (High Impact)

**Current state:** The `task-breakdown` skill asks the Tech Lead to manually identify same-wave file write conflicts and serialise them.

**Problem:** The `perspective-analysis` retrospective (PA-010/PA-011) documents a real failure where two parallel tasks modified `SearchableLayout.tsx`, causing cherry-pick merge conflicts.

**Recommendation:** Add automated conflict detection logic to the task-breakdown skill. After generating the plan JSON, parse `inputFiles` across tasks in the same wave and flag overlaps. Any shared-file write within a wave should force serialisation, not just "consider it."

### B. Gate Sprint Mode on Pattern Confidence (High Impact)

**Current state:** Sprint mode (skip explore, minimal planning) is available for any feature. The `patternCreationThreshold` in config is 2 (sources needed to create a pattern).

**Problem:** A pattern with 2 `learnedFrom` entries may have incomplete gotchas. Skipping the explore phase means known-unknown risks aren't surfaced.

**Recommendation:** Require `learnedFrom.length >= 3` before a feature qualifies for sprint mode. Add a `confidence` field to the pattern schema:

- `candidate` (1 source) — not eligible for sprint mode
- `emerging` (2 sources) — studio mode recommended, sprint allowed with explicit approval
- `proven` (3+ sources) — sprint mode eligible

### C. Explicit context7 Re-Query in execute-task (High Impact)

**Current state:** Each task runs in fresh context. The execute-task skill lists context7 MCP tools in `allowed-tools` but doesn't instruct agents to use them proactively.

**Problem:** Agents may rely on training data for library API signatures rather than verifying against current documentation. This is especially risky for fast-moving libraries (Next.js, Prisma, shadcn).

**Recommendation:** Add a step to execute-task.md: "Before implementing, query context7 for any library API you will call. Do not rely on training data for API signatures."

### D. Error Recovery Documentation in resume.md (Medium Impact)

**Current state:** The resume skill handles phase-based routing and stale task detection but is terse on failure modes.

**Missing recovery paths:**

- Cherry-pick merge conflict during wave merge-back
- Corrupted or missing state file
- Stale task that crashed mid-execution (worktree exists, no commit)
- Missing plan file referenced in state
- Agent timeout during execution (task still marked "running")

**Recommendation:** Add explicit failure handling blocks to resume.md with recovery instructions for each scenario.

### E. Periodic Recommendation Review (Medium Impact)

**Current state:** Retrospectives produce `.artery/recommendations/<slug>.md` files. These accumulate and require manual review.

**Recommendation:** Add a session-start hook or periodic prompt that checks for unreviewed recommendations and surfaces them. Alternatively, add a step to the explore phase: "Before starting exploration, check `.artery/recommendations/` for pending items relevant to this feature domain."

### F. Consolidate Documentation (Lower Impact)

Documentation is spread across:

- `CLAUDE.md` — conventions, agent roster, MCP servers, orchestration overview
- `docs/ORCHESTRATION-DESIGN.md` — conceptual orchestration design
- `docs/ORCHESTRATION-RESEARCH.md` — research notes
- `.artery/STATE-SCHEMA.md` — state file schema
- `.artery/PATTERN-SCHEMA.md` — pattern file schema
- `README.md` — setup and usage

**Recommendation:** Create a single `docs/FEATURE-DELIVERY-WALKTHROUGH.md` that walks through the full lifecycle from brief to merged PR, linking to the above documents at each phase. This is the missing "how to run a feature from start to finish" guide.

### G. Add Decision Tree for Skill/Command Selection (Lower Impact)

The repo has 15 commands across 4 categories. There's no quick-reference for "I have X — which command do I invoke?"

**Recommendation:** Add a decision tree to `CLAUDE.md` or a standalone doc:

```
Feature brief → /workflow:explore → /workflow:task-breakdown → /workflow:execute-task (per task) → /workflow:verify-spec → /git:pr-create
Bug fix → /planning:story (optional) → /workflow:tdd → /git:commit
Architecture question → /planning:adr
API design → /planning:api-design
Code review → /review:code-review
Tech debt assessment → /review:tech-debt
```

---

## Tool Alignment Matrix

### Commands → Allowed Tools (Verified)

| Command                   | allowed-tools                                                                                       | Status              |
| ------------------------- | --------------------------------------------------------------------------------------------------- | ------------------- |
| `git/commit`              | `Bash(git *)`                                                                                       | Correct             |
| `git/pr-create`           | `Bash(git *)`, `Bash(gh *)`, Read, Write, Edit                                                      | Correct             |
| `planning/adr`            | Read, `Bash(ls *)`, `Bash(find *)`                                                                  | Correct             |
| `planning/api-design`     | Read, `Bash(find *)`, `Bash(grep *)`                                                                | Correct             |
| `planning/story`          | Read                                                                                                | Correct             |
| `review/tech-debt`        | `Bash(git *)`, `Bash(wc *)`, `Bash(grep *)`, Read                                                   | Correct             |
| `review/test-plan`        | `Bash(git *)`, `Bash(grep *)`, Read                                                                 | Correct             |
| `review/code-review`      | `Bash(git *)`, `Bash(gh *)`, Read, Write                                                            | Correct             |
| `workflow/tdd`            | Read, Write, `Bash(npm/npx/node/git *)`, context7, sequential-thinking                              | Correct             |
| `workflow/explore`        | Read, **Write**, `Bash(gh/git *)`, context7, aws-docs, sequential-thinking                          | Fixed (added Write) |
| `workflow/resume`         | Read, Write, `Bash(git/gh *)`, **`Bash(jq *)`**, sequential-thinking                                | Fixed (added jq)    |
| `workflow/execute-task`   | Read, Write, `Bash(git/npm/npx/node *)`, context7, sequential-thinking, shadcn, aws-docs, terraform | Correct             |
| `workflow/retrospective`  | Read, `Bash(git/gh/jq *)`, Write, sequential-thinking                                               | Correct             |
| `workflow/task-breakdown` | Read, Write, `Bash(git *)`, sequential-thinking                                                     | Correct             |
| `workflow/verify-spec`    | Read, `Bash(git/npm/npx/gh *)`, Write, sequential-thinking                                          | Correct             |

### Agents → MCP Servers (Current State)

| Agent               | sequential-thinking | context7 | terraform | aws-knowledge | AWS API | shadcn | filesystem | playwright |
| ------------------- | :-----------------: | :------: | :-------: | :-----------: | :-----: | :----: | :--------: | :--------: |
| studio-director     |          x          |    x     |     x     |       x       |    x    |   x    |     x      |     x      |
| solutions-architect |          x          |    x     |     x     |       x       |    x    |   x    |     x      |     x      |
| product-manager     |          x          |    x     |           |               |         |        |     x      |     x      |
| tech-lead           |          x          |    x     |     x     |       x       |    x    |   x    |     x      |     x      |
| senior-frontend     |          x          |    x     |     x     |       x       |    x    |   x    |     x      |     x      |
| senior-backend      |          x          |    x     |     x     |       x       |    x    |   x    |     x      |     x      |
| senior-devops       |          x          |    x     |     x     |       x       |    x    |        |     x      |     x      |
| fullstack-mern      |          x          |    x     |     x     |       x       |    x    |        |            |            |

---

## Summary

The agent and command setup is production-grade and battle-tested across 5+ feature deliveries. The core orchestration pattern (explore → plan → execute → verify) with pattern library learning loops is well ahead of typical agentic workflows.

The highest-impact improvements are:

1. **Automated file-write conflict detection** in task-breakdown (prevents merge conflicts in parallel waves)
2. **Pattern confidence gating** for sprint mode (prevents incomplete gotcha coverage)
3. **Explicit context7 re-query** in execute-task (prevents stale API usage)
4. **Error recovery paths** in resume.md (prevents stuck workflows)

The lower-impact items (MCP cleanup, documentation consolidation, placeholder agent skeletons) improve maintainability but don't affect delivery quality.
