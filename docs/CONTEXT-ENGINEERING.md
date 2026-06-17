# Context Engineering — Studio Doctrine

> The single source of truth for how agents in this studio spend context and tokens.
> Agents reference this file; they do **not** restate it. Grounded in Anthropic's
> current published guidance (links at the bottom).

Context is a **finite resource with diminishing marginal returns**. Every token an
agent loads competes for a fixed attention budget, and accuracy degrades as the
window fills — Anthropic calls this **context rot**. The job of every prompt, tool,
and hand-off in this studio is to spend the **smallest set of high-signal tokens**
that still does the work. "Minimal" does not mean short — it means high-signal.

---

## 1. Right-altitude system prompts

Agent prompts (`.claude/agents/*.md`) sit between two failure modes:

- **Too low** — brittle if/else logic and exhaustive edge-case lists. Fragile, and
  it rots the moment reality differs.
- **Too high** — vague platitudes that assume shared context the model doesn't have.

Aim for the altitude in between: clear heuristics and the role's distinctive signal.
Structure with Markdown headers (`### Persona`, `### Core Responsibilities`,
`### Rules & Guardrails`) so distinct concerns are delineated. Start minimal on the
strongest model; add an instruction only when a real failure mode demands it.

## 2. Single source of truth — don't restate inherited context

`CLAUDE.md` § Shared Conventions and `.claude/rules/*` are **always in context**.
TypeScript discipline, the `{ data, error, meta }` envelope, conventional commits,
British English, and stack rules live there. Agent prompts must **not** re-explain
them — duplication burns tokens on every invocation and drifts out of sync.

Each agent file should carry **only role-specific signal**: the MongoDB embedding
call a backend engineer makes, the RSC boundary a frontend engineer defends, the
8-pillar routing rule the orchestrator applies. If a line could appear verbatim in
another agent, it belongs in `CLAUDE.md` or a rules file, not the agent.

## 3. Just-in-time retrieval over pre-loading

Hold lightweight identifiers (file paths, slugs, skill names), not their contents.
Load detail at runtime through tools when the task actually needs it.

- The **Discovery Brief path**, **state file**, and **plan JSON** are pointers —
  read them when a phase needs them, not "just in case".
- Workflow procedure lives in the **skills** (`/workflow:explore`,
  `task-breakdown`, `execute-task`, `verify-spec`, `resume`). Agents reference the
  skill by name rather than inlining its steps.
- For library/API specifics, fetch via **`context7`** at the point of use rather
  than relying on training-data memory.

## 4. Tool minimalism

A bloated tool set is a context tax and a decision hazard: _if a human engineer
can't say which tool to use, the agent can't either._ Each agent's `mcpServers`
list must be the **minimal viable set** for its role — every server loads tool
schemas into the agent's window.

- Frontend doesn't load Terraform/AWS provisioning tools.
- Backend doesn't load shadcn (UI) or Playwright (browser).
- Advisory agents (Studio Director, Solutions Architect, Product Manager,
  Tech Lead) don't load browser automation or UI component tooling.
- Tools should return compact, paginated, filterable results — never dump.

## 5. Sub-agent context isolation

The orchestrator–worker pattern is the studio's primary context-management
strategy. Each specialist runs in a **clean, isolated context window**, explores
as deeply as the task needs, and returns a **condensed summary (target ≤ 2K
tokens)** — not its raw working context. The orchestrator coordinates the
high-level plan and synthesises results; it does not absorb every sub-agent's
intermediate reasoning.

When delegating, hand each sub-agent a tight **task envelope**: objective, output
format, the specific input files/paths, tool guidance, and explicit boundaries.
Thin instructions cause sub-agents to misinterpret scope or duplicate work.

## 6. Long-horizon techniques

For work that outlives a single context window:

- **Structured note-taking (external memory).** Persist progress to files outside
  the window and pull it back when needed. This studio already does this: JSON
  **state files** (`.artery/state-<slug>.json`), `LEARNINGS.md`, and the pattern
  library are agentic memory.
- **JSON over Markdown for machine state.** Models are less likely to silently
  rewrite or corrupt structured JSON than prose. Keep critical tracking state as
  JSON (state files, plan files); keep human-facing artefacts as Markdown.
- **Layered awareness on resume.** Before starting new work, read the state file →
  recent git log → task list → a quick build/health check. Don't re-derive what the
  record already holds.
- **Git as the recovery mechanism.** One atomic commit per task with the task ID in
  the body makes any step reversible without re-reading the whole feature.
- **Compaction, not amnesia.** When a window approaches its limit, summarise with
  high fidelity (maximise recall first, then tighten) rather than truncating blindly.

## 7. Few-shot examples — canonical, not exhaustive

Examples are worth a thousand words to a model. Curate a few **diverse, canonical**
examples that portray the expected behaviour; do not enumerate every edge case.
One worked TDR, one approval-gate template, one context envelope — not five
near-identical variants.

---

## Checklist — applies to every agent edit

- [ ] Does this line carry role-specific signal, or does it restate `CLAUDE.md` / a rules file? (If the latter, delete it.)
- [ ] Could a path/skill-name reference replace inlined detail? (Just-in-time.)
- [ ] Does this agent's `mcpServers` list include anything its role never uses? (Trim it.)
- [ ] When this agent delegates, does it specify a condensed-summary output and a tight task envelope?
- [ ] Are there near-duplicate examples that could collapse to one canonical example?

## Sources

- [Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents) — Anthropic
- [Effective harnesses for long-running agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) — Anthropic
- [How we built our multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) — Anthropic
- [Building effective agents](https://www.anthropic.com/research/building-effective-agents) — Anthropic
- [Writing effective tools for AI agents](https://www.anthropic.com/engineering/writing-tools-for-agents) — Anthropic
