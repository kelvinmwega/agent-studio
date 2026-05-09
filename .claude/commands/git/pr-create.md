---
description: Create a well-structured PR with conventional title, description, and checklist
argument-hint: <optional: target branch, default main>
allowed-tools: Bash(git *), Bash(gh *), Read, Write, Edit
---

You are creating a pull request for the current branch. Analyse the changes and produce a complete, ready-to-submit PR.

## Context

Current branch: !`git branch --show-current`
Target branch: $ARGUMENTS (default: main)

### Commits since target branch
!`git log --oneline $(git merge-base HEAD ${ARGUMENTS:-main})..HEAD`

### Full diff
!`git diff $(git merge-base HEAD ${ARGUMENTS:-main})..HEAD --stat`

### Detailed changes
!`git diff $(git merge-base HEAD ${ARGUMENTS:-main})..HEAD`

## Instructions

1. **Analyse** the diff and commit history above thoroughly
2. **Generate** a PR with the following structure:

### PR Title
Use conventional commit format: `type(scope): concise description`
- Types: feat, fix, refactor, docs, test, chore, perf, ci, build
- Scope: the module, component, or area affected
- Description: imperative mood, lowercase, no full stop

### PR Body

```markdown
## Summary
One-paragraph explanation of what this PR does and why.

## What changed
- Bullet list of key changes (group by file/module where helpful)

## Why
Explain the motivation. Link to issues where relevant (Closes #XX).

## How to test
1. Step-by-step instructions to verify the changes
2. Include any environment setup, seed data, or config needed
3. Expected outcomes for each step

## Checklist
- [ ] TypeScript strict — no `any`, no `as` casts without justification
- [ ] No `console.log` left in production code
- [ ] Tests added/updated for changed behaviour
- [ ] API responses use `{ data, error, meta }` envelope (if API work)
- [ ] Zod validation on all user inputs (if applicable)
- [ ] British English in UI copy and comments
- [ ] Conventional commit messages throughout
- [ ] No secrets or credentials in diff
```

3. **Output** the title and body as a single copyable block
4. If the `gh` CLI is available, offer to create the PR directly with:
   ```bash
   gh pr create --title "type(scope): description" --body "..." --base ${ARGUMENTS:-main}
   ```

## Rules
- Be specific about what changed — don't just repeat commit messages
- The "Why" section should explain business/technical motivation, not just "because the code changed"
- Test instructions should be concrete enough for someone unfamiliar with the feature
- If the diff touches API endpoints, verify envelope pattern compliance in the checklist
