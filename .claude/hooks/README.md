# Hooks

Claude Code hooks are shell commands that fire automatically at specific lifecycle events — before and after tool calls, at session start, when Claude stops responding, and more. They provide **deterministic automation** that doesn't rely on the LLM deciding to run something.

Official docs: [Automate workflows with hooks](https://code.claude.com/docs/en/hooks-guide) · [Hooks reference](https://code.claude.com/docs/en/hooks)

---

## Hooks in this directory

| Script | Event | Matcher | Purpose |
|--------|-------|---------|---------|
| `scripts/format-on-save.sh` | `PostToolUse` | `Edit\|Write` | Run Prettier on TS/JS/TSX/JSX/CSS/MD files; `terraform fmt` on `.tf` files |
| `scripts/typecheck-on-save.sh` | `PostToolUse` | `Edit\|Write` | Run `tsc --noEmit` after editing TypeScript files (advisory, non-blocking) |
| `scripts/guard-sensitive-files.sh` | `PreToolUse` | `Edit\|Write` | Block edits to `.env`, `*.pem`, `*.key`, `terraform.tfvars`, `secrets.tf` |
| `scripts/session-context-inject.sh` | `SessionStart` | _(none)_ | Inject stack + conventions reminder into every new session |
| `scripts/test-on-change.sh` | `PostToolUse` | `Edit\|Write` | Auto-run Vitest when a `*.test.ts` / `*.spec.ts` file is saved |
| `scripts/notify-on-stop.sh` | `Stop` | _(none)_ | macOS desktop notification when Claude finishes a task |
| `scripts/audit-log.sh` | `PostToolUse` | `Bash` | Append every shell command Claude runs to `.claude/logs/audit.log` |

---

## Prerequisites

| Tool | Required by | Install |
|------|-------------|---------|
| `jq` | All scripts | `brew install jq` |
| `npx` / Node | format-on-save, typecheck-on-save, test-on-change | Included with Node.js |
| `prettier` | format-on-save | `npm install -D prettier` |
| `tsc` | typecheck-on-save | `npm install -D typescript` |
| `vitest` | test-on-change | `npm install -D vitest` |
| `terraform` | format-on-save (.tf files) | `brew install terraform` |
| `osascript` | notify-on-stop | Built-in on macOS |

---

## Activation

### 1. Make scripts executable

```bash
chmod +x .claude/hooks/scripts/*.sh
```

### 2. Wire hooks into settings

Merge the contents of `settings-template.json` into your `.claude/settings.json`:

```bash
# If you don't have a settings.json yet, copy it directly:
cp .claude/hooks/settings-template.json .claude/settings.json

# Otherwise, manually merge the "hooks" block into your existing file.
```

**Scope guidance:**
- Project-scoped (`.claude/settings.json`, committed to git): `SessionStart`, `PreToolUse`, `PostToolUse`
- User-scoped (`~/.claude/settings.json`, personal): `Stop` (notify-on-stop) — so notifications work across all projects

### 3. Verify

Run `/hooks` inside Claude Code to confirm all events are registered.

---

## Adding a new hook

1. Create a script in `scripts/` following the same pattern (read stdin, extract context with `jq`, fail gracefully)
2. Add the event + matcher + command to `settings-template.json`
3. Update the table in this README
4. Run `chmod +x scripts/your-hook.sh`

---

## Audit log

`scripts/audit-log.sh` writes to `.claude/logs/audit.log`. This directory is created automatically and is already ignored by the repo's `.gitignore` (`.claude/logs/*`), so audit logs are not committed by default. If you want logs committed (e.g., for compliance auditing), edit `.gitignore` to remove that rule.
