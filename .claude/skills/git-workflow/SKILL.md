---
name: git-workflow
description: Automatically enforces trunk-based development, conventional commits, branch naming, and PR standards when performing git operations. Triggers on branch creation, commit writing, PR preparation, and merge conflict resolution.
---

# Git Workflow Standards

When performing git operations, automatically apply these standards.

## Branch Strategy

- Trunk-based development: `main` is always deployable
- Short-lived feature branches: `feat/<slug>`, `fix/<slug>`, `chore/<slug>`, `docs/<slug>`
- Branch naming: `<type>/<kebab-case-description>` (e.g., `feat/vehicle-search`, `fix/ssl-connection`)
- Delete branches after merge — no long-lived branches
- Rebase or squash merge to keep `main` history clean

## Conventional Commits

Every commit message follows [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <description>

[optional body — explains WHY, not WHAT]

[optional footer — BREAKING CHANGE, issue refs]
```

Types:
- `feat` — new feature
- `fix` — bug fix
- `docs` — documentation only
- `style` — formatting, no logic change
- `refactor` — neither fix nor feature
- `perf` — performance improvement
- `test` — adding/fixing tests
- `chore` — maintenance (deps, CI, config)
- `ci` — CI/CD changes
- `build` — build system changes

Rules:
- Scope is required for non-trivial changes
- Description: imperative mood, lowercase, no period
- Body explains *why*, not *what* (the diff shows what)
- Breaking changes: `feat!:` or `BREAKING CHANGE:` in footer
- Reference issues: `Closes #123`, `Fixes #456`

## Commit Hygiene

- One logical change per commit — atomic, reviewable commits
- Never commit: `.env`, `node_modules/`, `.next/`, `dist/`, `*.pem`, `terraform.tfvars`
- Staged changes should pass type-check and lint before committing
- Amend the last commit for trivial fixes: `git commit --amend --no-edit`
- Interactive rebase to clean up before PR: `git rebase -i main`

## Pull Requests

- Title follows conventional commit format: `feat(auth): add Google OAuth refresh rotation`
- Description includes: what changed, why, how to test, screenshots (if UI)
- Link to related issues
- Keep PRs small and focused — <400 lines changed when possible
- Self-review before requesting review: read the diff as if you didn't write it

## Targeted Git Add

- Never use `git add -A` or `git add .` — it sweeps up untracked files from other agents/worktrees
- Always use targeted `git add`:
  ```bash
  git add src/features/vehicle-search.ts src/features/vehicle-search.test.ts
  ```
- Review staged files before committing: `git diff --staged`

## Merge Conflicts

- Prefer `git rebase main` over `git merge main` for feature branches
- When resolving conflicts: understand both changes, don't just pick one side
- After resolving: run type-check and tests to verify nothing broke
- If the conflict is complex: ask for help rather than guessing
