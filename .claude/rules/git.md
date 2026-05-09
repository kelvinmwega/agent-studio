# Git Rules

These rules apply to all git operations — commits, branches, and pull requests. Trunk-based development, conventional commits, clean history.

---

## Conventional commits

Every commit message follows this format:

```
type(scope): imperative description

Optional body — explain the why, not the what.
Closes #123
```

**Rules:**
- Type is lowercase: `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`, `build`
- Scope is the module or area: `auth`, `users`, `ui`, `infra`, `deps`
- Description is **imperative mood** (`add`, `fix`, `remove` — not `added`, `fixed`, `removes`)
- Description is **lowercase** — no sentence case
- **No full stop** at the end of the description
- Keep the first line under 72 characters

**Examples:**
```
feat(auth): add Google OAuth login
fix(ui): correct contrast ratio on dark mode cards
refactor(users): extract pagination logic to shared utility
docs(readme): add local development setup guide
chore(deps): bump next from 15.1.0 to 15.2.0
```

## Branch naming

| Type | Pattern | Example |
|------|---------|---------|
| New feature | `feat/short-description` | `feat/user-profile-page` |
| Bug fix | `fix/short-description` | `fix/login-redirect-loop` |
| Refactor | `refactor/short-description` | `refactor/auth-service-cleanup` |
| Documentation | `docs/short-description` | `docs/api-endpoint-guide` |
| Chores / deps | `chore/short-description` | `chore/upgrade-next-15` |
| CI/CD | `ci/short-description` | `ci/add-terraform-validate` |

## Trunk-based development

- **Main is always deployable** — never commit broken code to `main`
- Feature branches are **short-lived**: open a PR within 1–2 days, don't let branches drift
- No long-lived `develop` or `release` branches — use feature flags for in-progress work
- Rebase onto `main` before opening a PR — no merge commits in feature branches
- **No force-push to `main`** — ever

## Pull requests

PR title must match the conventional commit format (it becomes the squash commit message):
```
feat(dashboard): add revenue chart with date range filter
```

PR description must include:

```markdown
## Summary
One paragraph explaining what this PR does and why.

## What changed
- Bullet list of key changes

## How to test
1. Steps to verify the changes work
2. Expected outcomes

## Checklist
- [ ] TypeScript strict — no `any`, no unjustified `as` casts
- [ ] No `console.log` left in production paths
- [ ] Tests added or updated for changed behaviour
- [ ] API responses use `{ data, error, meta }` envelope
- [ ] British English in copy and comments
- [ ] No secrets or credentials in the diff
```

## Merging

- **Squash merge** for feature branches — keeps `main` history clean and linear
- Each squash commit message = the PR title (conventional commit format)
- Delete the source branch after merging
- No merge commits from feature branches into `main`

## Commit hygiene

- Commit logical units of work — not "WIP" or "stuff"
- Stage files selectively (`git add -p`) — don't commit unrelated changes together
- Run `tsc --noEmit` and tests before pushing — don't push broken code
- Review your own diff before opening a PR (`git diff main...HEAD`)
