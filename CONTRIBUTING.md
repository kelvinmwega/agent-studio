# Contributing to Agent-Studio

Thanks for your interest. Agent-Studio is a working framework — every contribution is genuinely useful, especially the "I tried this and it confused me" kind.

## Before you open a PR

1. **For non-trivial work, open an issue first.** Describe the problem you're solving and the rough shape of your fix. This avoids the heartbreak of a PR that takes you a weekend and gets closed because we'd already decided to go a different direction.
2. **Run `./scripts/setup.sh --check`** to confirm the placeholder substitution still produces a clean tree.
3. **If your contribution introduces a new pattern, write a retrospective.** Add a markdown file in `.artery/retrospectives/` with the format used by the existing entries. Patterns without retrospectives don't land — the framework's quality comes from explicit, written-down lessons.

## What we'll merge happily

- **Bug fixes** — anything where a skill misbehaves or an agent prompt produces broken output.
- **New memory providers** — implementations of the [`docs/MEMORY-PROVIDERS.md`](./docs/MEMORY-PROVIDERS.md) interface for SQLite, Redis, Postgres, or anything else. Each new provider lands with tests against the dev `docker-compose.dev.yml` resources where applicable.
- **New patterns** — `.artery/patterns/*.json` files extracted from real deliveries, with a backing retrospective.
- **Agent improvements** — sharper prompts, better-structured outputs, additional sections that close known failure modes. Reference the failure mode you're closing.
- **Documentation** — especially "I read this and got confused" fixes.
- **Worked examples for non-shipped stacks** — example agents tuned for non-Node stacks (Python/FastAPI, Go, Rust, etc.) live well as community contributions.

## What we'll push back on

- **Cosmetic prompt rewrites** without a named failure mode. Agent prompts are working text — small wording changes need a reason.
- **Removing opinionation.** The shipped prompts have opinions (API envelope pattern, no `any`, structured logging). If you disagree, fork and adjust — don't try to land "make it neutral" PRs.
- **New top-level dependencies.** The framework runs on shell + JSON deliberately. New dependencies need a hard justification.
- **Breaking the placeholder contract.** Anything that requires `setup.sh` to know about a new placeholder needs the placeholder added to `setup.sh` in the same PR.

## Local development

```bash
git clone https://github.com/{{USER_HANDLE}}/agent-studio
cd agent-studio
./scripts/setup.sh --user-name "Your Name" --user-email "you@example.com"

# Optional: dev memory backends
docker compose -f docker-compose.dev.yml up -d
```

The setup script is idempotent — running it again with different values re-templates the files.

## Memory provider development

If you're contributing a new memory provider:

1. Read [`docs/MEMORY-PROVIDERS.md`](./docs/MEMORY-PROVIDERS.md) end to end.
2. Implement the four operations (`get`, `put`, `delete`, `list`) in `scripts/lib/memory-<name>.sh` (or as a separate executable invoked from `memory.sh`).
3. Bring up `docker compose -f docker-compose.dev.yml up -d <service>` for the relevant backend (Redis, Postgres) — or add a service to that compose file if the backend you're targeting isn't there yet.
4. Add a row to the memory-provider table in `README.md`.
5. Write a retrospective in `.artery/retrospectives/` capturing what you learned implementing it. This is how the framework grows.

## Code of conduct

See [`CODE_OF_CONDUCT.md`](./CODE_OF_CONDUCT.md). The short version: be useful, be specific, don't be a dick.

## Licence

By contributing you agree your contributions are licensed under the [MIT licence](./LICENSE).
