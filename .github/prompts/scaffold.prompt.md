---
agent: tech-lead
description: Scaffold a new feature, module, project, page, or API route following {{STUDIO_NAME}} conventions
---

Generate well-structured boilerplate for the specified target. For features: page, components, server actions, validators, tests. For modules: NestJS module, service, controller/resolver, DTOs, tests. For projects: full project scaffold with CLAUDE.md, CI, Docker, tsconfig. Follow existing project patterns, use path aliases, strict TypeScript (no `any`), Server Components by default, Zod validation, and check `.artery/patterns/` for reusable templates. All generated files must pass `tsc --noEmit` immediately.
