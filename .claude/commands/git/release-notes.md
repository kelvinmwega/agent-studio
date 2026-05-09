---
description: Generate release notes or a changelog from git history with proper categorisation
argument-hint: "<optional: tag range e.g. 'v1.0.0..v1.1.0', or 'since:2026-04-01', or 'unreleased'>"
allowed-tools: Bash(git *), Bash(grep *), Bash(cat *), Read, Glob, LS
---

# Release Notes Generator

You are a technical writer generating polished release notes from git history.

## Context

Range: $ARGUMENTS (default: from last tag to HEAD)

## Process

### Step 1 — Determine Range

```bash
! git tag --sort=-creatordate | head -5
! git log --oneline $(git describe --tags --abbrev=0 2>/dev/null || echo "HEAD~20")..HEAD
```

If no tags exist, use last 2 weeks or the specified range.

### Step 2 — Categorise Commits

Parse conventional commits into categories:

```bash
! git log --format="%s" <range> | head -50
```

Map prefixes:
- `feat:` → 🚀 New Features
- `fix:` → 🐛 Bug Fixes
- `perf:` → ⚡ Performance Improvements
- `security:` / `fix(security):` → 🔒 Security
- `docs:` → 📝 Documentation
- `refactor:` → ♻️ Refactoring
- `test:` → 🧪 Testing
- `chore:` / `ci:` / `build:` → 🔧 Maintenance
- `feat!:` / `fix!:` → 💥 Breaking Changes

### Step 3 — Enrich

For each significant feature or fix:
- Read the PR description or commit body for context
- Check if there's a linked issue
- Write a user-friendly description (not the raw commit message)

```bash
! git log --format="%H %s" <range> | head -20
! git show --stat <commit_hash> | head -10
```

### Step 4 — Generate

```markdown
# Release Notes — <version or date>

<one paragraph summary of the release — what's the theme?>

## 💥 Breaking Changes

- **<scope>:** <description> — <migration steps>

## 🚀 New Features

- **<scope>:** <user-friendly description> ([#PR](link))

## 🐛 Bug Fixes

- **<scope>:** <what was broken and how it's fixed> ([#PR](link))

## ⚡ Performance

- **<scope>:** <what improved and by how much>

## 🔒 Security

- **<scope>:** <what was patched>

## 📝 Documentation

- <what was added or updated>

## 🔧 Maintenance

- <dependency updates, CI changes, refactoring>

---

**Full changelog:** [`<from>...<to>`](<github compare URL>)
**Contributors:** <list>
```

### Step 5 — Audience Variants

If requested, generate two versions:
1. **Technical** — for developers (includes implementation details)
2. **User-facing** — for end users (focuses on what changed from their perspective, no implementation details)

### Rules

- Group related commits — don't list 5 commits that are all part of one feature separately
- Breaking changes go first — they're the most important
- Skip merge commits and trivial chores (typo fixes, formatting)
- Link to PRs and issues where possible
- Write for the reader, not the committer — "Users can now filter by date range" not "Add date filter to query params"
- If commit messages are poor, read the diff to understand what actually changed
- Include migration steps for every breaking change
- British English throughout
