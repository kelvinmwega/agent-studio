# Pattern Schema

> This file documents the contract for pattern template files in `.artery/patterns/`.
> Patterns are reusable delivery templates extracted from past feature deliveries.
> They are referenced by the `task-breakdown` skill (Step 0) and surfaced to executing agents via task notes.
> Pattern files are **committed to the agents repo** — they are studio IP, not ephemeral runtime state.

---

## Schema (v1)

```jsonc
{
  "name": "search-with-filtering", // kebab-case, unique across all patterns
  "version": 1, // Increment when breaking changes are made to this specific pattern
  "description": "...", // One sentence: what type of feature this pattern covers

  // Keywords used to detect a match during task breakdown.
  // The Tech Lead compares these against the feature brief and design doc keywords.
  // Keep matchSignals concrete and specific — avoid generic words like "page" or "data".
  "matchSignals": ["search", "filter", "query", "URL params", "debounce"],

  // The canonical task breakdown for this pattern.
  // These are starting-point tasks — the Tech Lead adapts them to the specific feature.
  // Include notes that reference specific gotchas (agents see these in their context envelope).
  "typicalTasks": [
    {
      "title": "...", // Concise task title
      "agent": "...", // Agent slug: senior-backend-engineer, senior-frontend-engineer, etc.
      "complexity": "S", // S (<15 min), M (15-30 min), L (30-45 min)
      "notes": "...", // Optional: caveats, prior art references, gotcha warnings
    },
  ],

  // Expected number of parallel waves for this pattern.
  // Used as a planning estimate — actual waves may differ.
  "typicalWaves": 3,

  // Concrete failure modes from past deliveries.
  // These are surfaced in task notes so executing agents know the traps before they fall in them.
  // Be specific: quote the bug, not a vague description.
  "gotchas": [
    "Zod pipeline ordering: .transform() runs on already-validated output — reorder or use .preprocess()",
    "Debounce + URL state: use a ref for the latest value to prevent stale closure firing",
  ],

  // Additional acceptance criteria the verify-spec pass should check.
  // Derived from recurring failures — things unit tests often miss.
  "qualityChecklist": [
    "Cross-tenant isolation test exists",
    "Stale closure prevention verified (ref pattern or cleanup function)",
  ],

  // Which past deliveries established or extended this pattern.
  // Drives confidence: 1 delivery = tentative, 3+ deliveries = well-proven.
  "learnedFrom": [
    {
      "feature": "vehicle-search", // Feature slug
      "project": "fleet-management", // Target project name
      "pr": 17, // PR number (integer)
      "date": "2026-04-09", // Merge date (UTC date — date -u +%Y-%m-%d)
    },
  ],

  "createdAt": "2026-04-11", // UTC date — date -u +%Y-%m-%d — when this pattern was first created
  "updatedAt": "2026-04-11", // UTC date — date -u +%Y-%m-%d — when this pattern was last modified
}
```

---

## Field Reference

| Field                       | Type                    | Required | Notes                                                                                     |
| --------------------------- | ----------------------- | -------- | ----------------------------------------------------------------------------------------- |
| `name`                      | `string`                | Yes      | Filename without `.json`. kebab-case.                                                     |
| `version`                   | `integer`               | Yes      | Start at 1. Git history tracks content changes — only bump for structural schema changes. |
| `description`               | `string`                | Yes      | One sentence. No full stop.                                                               |
| `matchSignals`              | `string[]`              | Yes      | 3–12 keywords. Used for substring matching against feature brief + design doc. More signals = better matching; keep them concrete and specific.             |
| `typicalTasks`              | `object[]`              | Yes      | At least 4 tasks. Include the test tasks — they're not optional.                          |
| `typicalTasks[].title`      | `string`                | Yes      | Imperative. Matches the format of actual plan task titles.                                |
| `typicalTasks[].agent`      | `string`                | Yes      | Exact agent slug from `.claude/agents/`.                                                  |
| `typicalTasks[].complexity` | `"S"` \| `"M"` \| `"L"` | Yes      | Honest estimates from real deliveries.                                                    |
| `typicalTasks[].notes`      | `string`                | No       | Include pattern-sourced gotcha warnings. Use a recognisable prefix (e.g., `⚠️ Pattern gotcha:`, `WARNING — Pattern gotcha:`, or similar).             |
| `typicalWaves`              | `integer`               | Yes      | Expected wave count. Reality may differ — this is a planning hint.                        |
| `gotchas`                   | `string[]`              | Yes      | Concrete failure modes. At least 2. No gotchas = the pattern isn't mature yet.            |
| `qualityChecklist`          | `string[]`              | Yes      | Additional verify-spec checks. At least 1.                                                |
| `learnedFrom`               | `object[]`              | Yes      | At least 1 delivery. Patterns with only 1 source should be marked as candidates (see creation threshold in config). 2+ deliveries confirm the pattern is stable.  |
| `learnedFrom[].pr`          | `integer \| null`       | Yes      | PR number. Use `null` when the delivery pre-dates the orchestration engine or the PR is unknown.  |
| `learnedFrom[].date`        | `string`                | Yes      | UTC date of the merge (`YYYY-MM-DD`). Generate via `date -u +%Y-%m-%d`.                   |
| `candidate`                 | `boolean`               | No       | `true` if this pattern has fewer sources than `patternCreationThreshold`. Candidate patterns are drafts — useful but not yet battle-tested. Default: `false` (omit when not a candidate). |
| `candidateNote`             | `string`                | No       | Explanation of why this is a candidate and what would promote it to a full pattern.        |
| `createdAt`                 | `string`                | Yes      | UTC date (`YYYY-MM-DD`). Generate via `date -u +%Y-%m-%d`.                                |
| `updatedAt`                 | `string`                | Yes      | UTC date (`YYYY-MM-DD`). Generate via `date -u +%Y-%m-%d`. Update whenever gotchas or tasks change. |

---

## How Patterns Are Created

Patterns are created by the **retrospective skill** (`.claude/commands/workflow/retrospective.md`) after a delivery completes.

**Minimum threshold:** Read `learning.patternCreationThreshold` from `.artery/config.json` (default: 2). Patterns with fewer sources than the threshold should be marked as candidates — created with a note in the retrospective that the pattern needs further validation. This allows single-source patterns to exist as early drafts while flagging that they haven't been battle-tested.

**Who creates them:** The Tech Lead, during the retrospective step. {{USER_NAME}} does not need to approve pattern file creation — it is part of the retrospective output.

**Who updates them:** The Tech Lead, during any subsequent retrospective where the pattern is matched. New gotchas, additional `learnedFrom` entries, and refined task notes are added incrementally.

**Versioning:** The `version` field only bumps when the schema itself changes (e.g., a new required field is added). Content changes (new gotchas, updated tasks) are tracked via git history — no version bump needed.

---

## How Patterns Are Consumed

The `task-breakdown` skill checks `.artery/patterns/` at the start of every breakdown (Step 0):

1. Read all `matchSignals` from all pattern files
2. Compare against keywords in the feature brief and design document
3. If a match is found, load the matching pattern as a starting reference
4. Include `gotchas` in relevant task `notes` with a recognisable prefix (e.g., `⚠️ Pattern gotcha:`)
5. Include `qualityChecklist` as additional verify-spec acceptance criteria
6. Note in PLAN.md: `Based on pattern: <name> (learned from: <learnedFrom[0].feature>, ...)`

The pattern is a **reference**, not a rigid template. The Tech Lead adapts it to the specific feature — adding, removing, or modifying tasks as needed.

---

## Naming Conventions

Pattern names should describe the **type of feature**, not a specific implementation:

| Good                    | Avoid                            |
| ----------------------- | -------------------------------- |
| `search-with-filtering` | `vehicle-search` (too specific)  |
| `prisma-crud`           | `customer-crud` (too specific)   |
| `status-state-machine`  | `job-card-status` (too specific) |
| `dashboard-widget`      | `analytics-chart` (too specific) |

Patterns are cross-project. A `prisma-crud` pattern learned on Fleet Log applies equally to F1 Companion or any future project.
