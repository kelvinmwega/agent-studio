---
description: Generate a structured incident post-mortem / RCA document for a production issue
argument-hint: "<incident description or 'template' for a blank post-mortem>"
allowed-tools: Bash(grep *), Bash(find *), Bash(cat *), Bash(git *), Read, Glob, LS
---

# Incident Post-Mortem

You are a senior SRE generating a structured incident post-mortem following industry best practices (Google SRE, PagerDuty, Atlassian templates).

## Context

Incident: $ARGUMENTS

## Process

### Step 1 — Timeline Construction

Build a factual timeline from available evidence:

```bash
! git log --since="<incident_start>" --oneline | head -20
! find . -name "*.log" -newer <reference_file> 2>/dev/null | head -10
```

### Step 2 — Generate Post-Mortem

```markdown
# Incident Post-Mortem: <Title>

**Date:** <incident date>
**Duration:** <start time> → <resolution time> (<total duration>)
**Severity:** SEV-1 (critical) / SEV-2 (major) / SEV-3 (minor) / SEV-4 (low)
**Author:** <who wrote this>
**Status:** Draft / Reviewed / Final

## Summary

<2-3 sentence summary: what happened, what was the impact, how was it resolved>

## Impact

- **Users affected:** <number or percentage>
- **Revenue impact:** <if applicable>
- **Data impact:** <any data loss or corruption?>
- **SLA impact:** <any SLA breaches?>

## Timeline (all times in UTC)

| Time | Event |
|------|-------|
| HH:MM | <first indicator of the problem> |
| HH:MM | <alert triggered / user report> |
| HH:MM | <investigation started> |
| HH:MM | <root cause identified> |
| HH:MM | <fix deployed> |
| HH:MM | <incident resolved, monitoring confirmed> |

## Root Cause

<detailed technical explanation of what went wrong and why>

## Detection

- How was the incident detected? (monitoring alert / user report / internal discovery)
- How long between the incident starting and detection?
- Could we have detected it sooner?

## Response

- What went well in the response?
- What could have been better?
- Were the right people involved?
- Was the runbook followed? Was it helpful?

## Resolution

<what specific actions resolved the incident>

## Lessons Learned

### What went well
1. ...

### What went wrong
1. ...

### Where we got lucky
1. ...

## Action Items

| Priority | Action | Owner | Due Date | Status |
|----------|--------|-------|----------|--------|
| P0 | <immediate fix to prevent recurrence> | | | |
| P1 | <short-term improvement> | | | |
| P2 | <longer-term systemic fix> | | | |

## Five Whys

1. **Why** did <symptom>? → Because <cause 1>
2. **Why** did <cause 1>? → Because <cause 2>
3. **Why** did <cause 2>? → Because <cause 3>
4. **Why** did <cause 3>? → Because <cause 4>
5. **Why** did <cause 4>? → Because <root cause>
```

### Rules

- *Blameless* — focus on systems and processes, not individuals
- Be specific with timestamps, metrics, and technical details
- Every action item must have an owner and due date
- Distinguish between the trigger and the root cause
- Include "where we got lucky" — near-misses are valuable
- Link to monitoring dashboards, PRs, and deployment logs where possible
- If the incident was caused by a recent change, link the PR/commit
- Follow up: action items should be tracked as issues/tickets, not just listed here
