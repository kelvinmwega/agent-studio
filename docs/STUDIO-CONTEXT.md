# {{STUDIO_NAME}} Studio Context

> **✏️ Edit me.** This file is the example portfolio used by the framework's authors — a stand-in to make the agent prompts useful out of the box. **Replace the "What {{STUDIO_NAME}} is" paragraph and the portfolio table with your own studio's content.** Keep the section headings (the agents reference them by name) and the table shape (Project / Focus columns).
>
> **Purpose:** Shared minimum that multiple agents need to know about {{STUDIO_NAME}}. Both the Studio Director and the Delivery Orchestrator reference this file so the one-liner studio description and the portfolio list live in exactly one place. Deep strategic framework (brand pillars, business models, decision frameworks, vertical prioritisation) lives **only** in the Studio Director prompt — do not duplicate it here.
>
> **Change cadence:** Slow (yearly-ish). A PR that touches this file should be rare and deliberate.
>
> **Referenced by:** `.claude/agents/studio-director.md`, `.claude/agents/delivery-orchestrator.md`, `CLAUDE.md`.

---

## What {{STUDIO_NAME}} is

*Replace this paragraph with a one- or two-sentence description of your studio. Keep it short — agents read this verbatim.*

Example (delete and replace):

> {{STUDIO_NAME}} is an AI-supported digital product studio that builds cloud-native applications across regulated and data-intensive industries. Small team, high autonomy, full-stack ownership. AI-native delivery and a reusable infrastructure spine are core to how we ship.

## Portfolio (current)

*Replace the rows below with your studio's actual projects. Keep the columns.*

| Project | Focus |
| --- | --- |
| `e-commerce` | Serverless-first Next.js + Lambda + Terraform monorepo (retail/commerce) |
| `NewsPulse` | AI-powered news feed — Next.js SSG + Gemini AI, zero-server delivery |
| `Personalised-Care` | Enterprise healthcare platform — CQC/Ofsted/GDPR-compliant, offline-first microservices |
| `shared-infrastructure` | Shared Terraform IaC spine — Route 53, ACM, CloudFront |
| `{{REPO_HANDLE}}` | AI-augmented SDLC agents + Copilot chat modes (this repo) |
| `f1-companion` | Real-time telemetry dashboard — GraphQL + Aurora Serverless + App Runner |
| `fleet-log` | Logistics tracking and search — Prisma + Postgres + Next.js |
| `alexa-kai` | Alexa Custom Skill + Lambda voice interface |
| DLT / IOTA Tangle | First-hand build experience — feeless DAG-based DLT for IoT/logistics provenance |

## How agents should use this file

- **Studio Director:** references this file for the portfolio list only. The strategic framework (verticals, business models, brand pillars, decision frameworks) stays in the agent prompt.
- **Delivery Orchestrator:** references this file to validate `targetProject` values and to know the portfolio at a glance. Does **not** reason about strategy — if a feature brief raises strategic questions, the orchestrator hands back to the Studio Director.
- **Other agents (Solutions Architect, Tech Lead, engineers):** may read this file for portfolio context during cross-project work. Not required for single-project delivery.

## What NOT to add here

- Per-project technical details (those live in the project's own `CLAUDE.md`)
- Vertical prioritisation (Studio Director prompt only)
- Brand pillars, business models A/B/C (Studio Director prompt only)
- Decision frameworks (Studio Director prompt only)
- Orchestration mechanics (Delivery Orchestrator prompt only)

Keeping this file small is the point. If it grows beyond the studio one-liner and the portfolio list, it has drifted into territory that belongs elsewhere.
