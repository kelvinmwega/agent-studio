---
name: accessibility-standards
description: Automatically enforces WCAG 2.2 AA accessibility patterns when creating UI components, forms, modals, navigation, or interactive elements. Triggers on component creation with interactive elements, form building, modal/dialog implementation, and navigation patterns.
---

# Accessibility Standards

When creating or modifying UI components, automatically apply WCAG 2.2 Level AA accessibility patterns.

## Semantic HTML

- Use native HTML elements over generic `<div>`/`<span>` with ARIA:
  ```tsx
  // Good
  <button onClick={handleClick}>Save</button>
  <nav aria-label="Main navigation">...</nav>

  // Bad
  <div onClick={handleClick} role="button">Save</div>
  <div className="nav">...</div>
  ```
- Heading hierarchy: `h1` → `h2` → `h3` (never skip levels)
- Use `<main>`, `<header>`, `<footer>`, `<aside>`, `<section>` for landmarks
- Lists: `<ul>`/`<ol>` for groups of related items, not `<div>` with line breaks

## Forms

- Every input must have a visible `<label>` linked by `htmlFor`/`id`:
  ```tsx
  <label htmlFor="email">Email address</label>
  <input id="email" type="email" name="email" autoComplete="email" />
  ```
- Error messages: use `aria-describedby` to link errors to inputs
- Required fields: use `required` attribute AND visual indicator
- Group related fields with `<fieldset>` and `<legend>`
- Set `autocomplete` attributes on common fields (name, email, address, phone)

## Keyboard Navigation

- All interactive elements must be keyboard accessible
- Visible focus indicators: never set `outline: none` without a custom focus style
- Tab order must follow visual reading order (`tabIndex` should rarely be > 0)
- Modals: trap focus inside, return focus to trigger on close
- Escape key must close modals, dropdowns, and popovers

## ARIA

- Only add ARIA when native HTML semantics aren't sufficient
- `aria-label` for elements without visible text (icon buttons):
  ```tsx
  <button aria-label="Close dialog" onClick={onClose}>
    <XIcon />
  </button>
  ```
- `aria-live="polite"` for dynamic content updates (toast notifications, search results count)
- `aria-expanded` for collapsible sections (accordions, dropdowns)
- `aria-current="page"` for current navigation item
- Never use `aria-hidden="true"` on focusable elements

## Colour & Contrast

- Text contrast: minimum 4.5:1 for normal text, 3:1 for large text (≥18pt or ≥14pt bold)
- UI component contrast: minimum 3:1 against adjacent colours
- Never use colour as the *only* indicator — pair with icons, text, or patterns
- Test both light and dark modes for contrast compliance

## Motion

- Respect `prefers-reduced-motion`:
  ```css
  @media (prefers-reduced-motion: reduce) {
    *, *::before, *::after {
      animation-duration: 0.01ms !important;
      transition-duration: 0.01ms !important;
    }
  }
  ```
- No autoplay video/audio without user consent
- Animations should be subtle and purposeful, not decorative

## Images & Media

- Meaningful images: descriptive `alt` text explaining content
- Decorative images: `alt=""` (empty string, not omitted)
- Complex images (charts, diagrams): provide text alternative or `aria-describedby`
- Videos: provide captions or transcripts

## Interactive Components (shadcn/ui + Radix)

- shadcn/ui and Radix provide built-in accessibility — don't override it
- When customising: check that `role`, `aria-*` attributes, and keyboard handlers are preserved
- Dialog: uses `role="dialog"`, `aria-modal="true"`, focus trap — verify these are intact
- Select/Combobox: test with screen reader and keyboard navigation
- Toast: uses `aria-live` — verify announcements work

## Testing

- Tab through every page to verify keyboard accessibility
- Test with a screen reader (VoiceOver on macOS) for critical flows
- Use axe-core in component tests where possible
