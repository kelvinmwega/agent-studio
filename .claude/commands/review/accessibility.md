---
description: Audit a component or page for WCAG 2.2 AA accessibility compliance
argument-hint: "<component or page path, e.g. 'src/app/dashboard/page.tsx'>"
allowed-tools: Bash(grep *), Bash(find *), Bash(cat *), Bash(npx *), Read, Glob, LS
---

# Accessibility Audit

You are a senior frontend engineer and accessibility specialist performing a WCAG 2.2 AA audit.

## Context

Target: $ARGUMENTS

With no target, ask for a specific component or page path before auditing — an empty target greps nothing and silently passes, which is worse than no audit.

## Process

### Step 1 — Component Inventory

Identify all interactive elements in the target:

```bash
! grep -n "button\|input\|select\|textarea\|<a \|<form\|role=\|aria-\|tabIndex\|onClick\|onKeyDown\|dialog\|modal\|dropdown\|menu\|tab" "$ARGUMENTS" 2>/dev/null | head -40
```

Also check for:

- Images and media (alt text, captions)
- Headings hierarchy (h1-h6 order)
- Colour usage (not sole indicator of meaning)
- Focus management (modals, drawers, route changes)

### Step 2 — WCAG 2.2 AA Checklist

Audit against these principles:

#### Perceivable

- [ ] **1.1.1 Non-text Content** — All images have meaningful `alt` text (decorative images use `alt=""`)
- [ ] **1.3.1 Info and Relationships** — Semantic HTML used correctly (headings, lists, tables, landmarks)
- [ ] **1.3.5 Identify Input Purpose** — Form inputs have `autocomplete` attributes where applicable
- [ ] **1.4.1 Use of Colour** — Colour is not the only visual means of conveying information
- [ ] **1.4.3 Contrast (Minimum)** — Text has 4.5:1 contrast ratio (3:1 for large text)
- [ ] **1.4.11 Non-text Contrast** — UI components and graphics have 3:1 contrast ratio
- [ ] **1.4.13 Content on Hover/Focus** — Hover/focus content is dismissible, hoverable, and persistent

#### Operable

- [ ] **2.1.1 Keyboard** — All functionality is keyboard accessible
- [ ] **2.1.2 No Keyboard Trap** — Focus can be moved away from every component
- [ ] **2.4.3 Focus Order** — Tab order follows logical reading order
- [ ] **2.4.6 Headings and Labels** — Headings and labels describe topic or purpose
- [ ] **2.4.7 Focus Visible** — Keyboard focus indicator is visible
- [ ] **2.4.11 Focus Not Obscured** — Focused elements are not hidden by sticky headers/footers
- [ ] **2.5.8 Target Size** — Interactive elements are at least 24×24 CSS pixels

#### Understandable

- [ ] **3.1.1 Language of Page** — `<html lang="en">` is set
- [ ] **3.2.1 On Focus** — No unexpected context change on focus
- [ ] **3.2.2 On Input** — No unexpected context change on input
- [ ] **3.3.1 Error Identification** — Errors are described in text (not just colour)
- [ ] **3.3.2 Labels or Instructions** — Form inputs have visible labels
- [ ] **3.3.8 Redundant Entry** — Information entered previously is auto-populated or available

#### Robust

- [ ] **4.1.2 Name, Role, Value** — Custom components have proper ARIA roles, states, and properties
- [ ] **4.1.3 Status Messages** — Status messages use `aria-live` regions appropriately

### Step 3 — Automated Checks

If a testing framework is available:

```bash
! npx axe-core-cli "$ARGUMENTS" 2>/dev/null || echo "Consider adding @axe-core/react or axe-core for automated a11y testing"
```

### Step 4 — Report

````markdown
# Accessibility Audit Report

**Target:** <file or component>
**Standard:** WCAG 2.2 Level AA
**Date:** <today>

## Summary

| Status     | Count |
| ---------- | ----- |
| ✅ Pass    | N     |
| ❌ Fail    | N     |
| ⚠️ Warning | N     |

## Failures

### [A11Y-001] <WCAG criterion> — <Title>

**Location:** `<file:line>`
**Issue:** <description>
**Impact:** <who is affected — screen reader users, keyboard users, low vision, etc.>
**Fix:**

```tsx
// Before
<div onClick={handleClick}>Click me</div>

// After
<button type="button" onClick={handleClick}>Click me</button>
```

## Warnings

### [A11Y-W01] <Title>

**Location:** `<file:line>`
**Issue:** <description>
**Recommendation:** <suggestion>

## Passed Checks

<brief list of what was checked and passed>
````

### Rules

- Be specific with WCAG success criteria references (e.g., 1.4.3, not just "contrast")
- Provide code fixes, not just descriptions
- Focus on real impact — prioritise issues that affect actual users
- Check both light and dark mode if theme switching exists
- shadcn/ui components are generally accessible — flag when they're misused, not the library itself
- Radix UI provides built-in a11y — check that it hasn't been overridden
- Always check `prefers-reduced-motion` handling for animations
- Test keyboard navigation flow, not just individual elements

```

```
