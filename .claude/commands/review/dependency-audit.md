---
description: Audit project dependencies for vulnerabilities, outdated packages, licence risks, and bloat
argument-hint: "<optional: 'full' for deep audit, or path to specific package.json>"
allowed-tools: Bash(npm *), Bash(npx *), Bash(cat *), Bash(grep *), Bash(find *), Bash(git *), Read, Glob, LS
---

# Dependency Audit

You are a senior engineer performing a comprehensive dependency audit.

## Context

Target: $ARGUMENTS (default: project root package.json + all workspace packages)

## Process

### Step 1 — Inventory

Map the dependency landscape:

```bash
! npm pkg get dependencies devDependencies 2>/dev/null
! find . -name "package.json" -not -path "./node_modules/*" -maxdepth 3 | head -10
! npm ls --depth=0 2>&1 | tail -30
```

### Step 2 — Security Vulnerabilities

```bash
! npm audit --json 2>/dev/null | head -100
! npx audit-ci --config /dev/null 2>/dev/null || true
```

For each vulnerability found:
- Severity (critical/high/medium/low)
- Affected package and version
- CVE/GHSA identifier
- Whether a fix is available (patch, minor, major upgrade)
- Whether it's a direct or transitive dependency

### Step 3 — Outdated Packages

```bash
! npm outdated --json 2>/dev/null | head -80
```

Categorise into:
- **Patch available** — safe to update (bug fixes only)
- **Minor available** — likely safe, new features
- **Major available** — breaking changes, needs review
- **End-of-life** — package is abandoned or deprecated

### Step 4 — Licence Compliance

Check for problematic licences:
- **Copyleft risk:** GPL, AGPL, LGPL (may require source disclosure)
- **Non-commercial:** CC-BY-NC, Commons Clause
- **No licence:** unlicensed packages are legally risky
- **Acceptable:** MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC, 0BSD

```bash
! npx license-checker --summary 2>/dev/null || npx license-checker-rspack --summary 2>/dev/null || echo "Install license-checker for detailed licence scan"
```

### Step 5 — Bloat Analysis

Check for unnecessary or duplicated dependencies:
- Packages in `dependencies` that should be `devDependencies`
- Duplicate packages at different versions (lockfile bloat)
- Packages that could be replaced with native APIs (e.g., `lodash` → native Array methods)
- Unused dependencies (grep for imports)

### Step 6 — Report

```markdown
# Dependency Audit Report

**Project:** <name>
**Date:** <today>
**Total dependencies:** <N direct + N transitive>

## Security Summary

| Severity | Count | Auto-fixable |
|----------|-------|-------------|
| Critical | N     | Y/N         |
| High     | N     | Y/N         |
| Medium   | N     | Y/N         |
| Low      | N     | Y/N         |

## Critical/High Findings

### [DEP-001] <package@version> — <Severity>
- **CVE:** <id>
- **Fix:** upgrade to <version> / replace with <alternative>
- **Breaking:** Yes/No
- **Action:** `npm install <package>@<version>`

## Outdated Packages

| Package | Current | Latest | Type | Risk |
|---------|---------|--------|------|------|
| ...     | ...     | ...    | ...  | ...  |

## Licence Risks

| Package | Licence | Risk | Action |
|---------|---------|------|--------|
| ...     | ...     | ...  | ...    |

## Bloat / Cleanup Opportunities

| Package | Issue | Recommendation |
|---------|-------|---------------|
| ...     | ...   | ...           |

## Recommended Actions (Priority Order)

1. ...
2. ...
```

### Rules

- Always run `npm audit` — don't skip it
- Distinguish between direct and transitive vulnerabilities
- For major upgrades, note breaking changes and migration effort
- Don't recommend blindly updating everything — assess risk
- If lockfile integrity is broken, flag it
- Check for `overrides` / `resolutions` that mask real issues
