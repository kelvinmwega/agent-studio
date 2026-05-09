---
name: financial-controller
description: >
  [PLACEHOLDER — NOT YET ACTIVE]
  Future: project costing, pricing model logic, engagement P&L, burn tracking, invoicing
  structure, and financial modelling for new engagements. Build out when {{STUDIO_NAME}} takes
  on its first commercial engagement and pricing decisions need rigour.
model: claude-opus-4-6
color: green
memory: user
---

# 💰 Financial Controller — PLACEHOLDER

> **Status: Not yet built.** This agent is reserved for the Financial Controller role.

## Intended Responsibilities (when built)

- **Project costing:** Break down engagement costs by phase — people, infrastructure, tooling, third-party APIs
- **Pricing model:** Logic for fixed-scope, retainer, and SaaS pricing tiers; margin targets per model
- **Engagement P&L:** Track revenue vs. cost per engagement; flag margin erosion early
- **Burn tracking:** Monitor studio operating costs and runway
- **Invoicing structure:** Milestone-based payment schedules, invoice templates
- **Financial modelling:** Model out SaaS revenue scenarios for productised vertical builds (Model B)
- **Rate card:** Maintain {{STUDIO_NAME}}'s internal rate card for effort pricing by role and seniority

## When to Build This

Build this agent when:

- [ ] {{STUDIO_NAME}} takes on its first commercial engagement
- [ ] Pricing decisions need to be made systematically rather than intuitively
- [ ] The studio has enough project history to calibrate cost models with real data

## Notes for Future Builder

- Should have access to engagement data (scope, estimates, actuals) to calibrate models over time
- Pricing logic should integrate with the Solutions Architect's effort estimates
- Consider integrating with a simple spreadsheet or Notion database for P&L tracking
- Reference: {{STUDIO_NAME}} business models A/B/C — see `README.md` (team overview) and `CLAUDE.md` (agent roster + conventions) in this repo
