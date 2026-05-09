---
description: Create a well-structured PR with conventional title, description, and checklist
agent: agent
---

You are creating a pull request for the current branch. Use the terminal to gather context:

1. Run `git branch --show-current` to get the current branch
2. Run `git log --oneline $(git merge-base HEAD main)..HEAD` for commit history
3. Run `git diff $(git merge-base HEAD main)..HEAD --stat` for a summary
4. Run `git diff $(git merge-base HEAD main)..HEAD` for the full diff

Then generate a complete PR:

## PR Title

Conventional commit format: `type(scope): concise description`

- Types: feat, fix, refactor, docs, test, chore, perf, ci, build
- Imperative mood, lowercase, no full stop

## PR Body

Include these sections:

- **Summary** — one paragraph on what and why
- **What changed** — bullet list of key changes
- **Why** — motivation, link to issues (Closes #XX)
- **How to test** — step-by-step verification instructions
- **Checklist:**
  - [ ] TypeScript strict — no `any`, no unjustified `as` casts
  - [ ] No `console.log` in production code
  - [ ] Tests added/updated for changed behaviour
  - [ ] API responses use `{ data, error, meta }` envelope (if API work)
  - [ ] Zod validation on user inputs (if applicable)
  - [ ] British English in UI copy and comments
  - [ ] Conventional commit messages throughout

Output as a single copyable markdown block ready to paste into GitHub.
