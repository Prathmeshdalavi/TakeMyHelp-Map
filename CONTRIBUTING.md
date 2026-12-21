# Contributing

## Workflow

1. Branch from `main`: `feat/<scope>-<short-name>`, `fix/...`, `chore/...`.
2. Keep changes within one module boundary where possible.
3. Run `pnpm format`, `pnpm lint` and `pnpm typecheck` before pushing.
4. Open a pull request; CI must pass.

## Rules

- Reusable code goes in `packages/`; app-specific code in `apps/`. Packages never import from apps.
- Do not duplicate Takemyhelp business logic or create a second backend.
- Never commit secrets, API keys, credentials or real `.env` files. Use `.env.example` placeholders.
- Keep browser and server Google keys separate and restricted.
- Commit style: Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).
- New features need tests: Vitest (unit), Playwright (e2e), JUnit (backend).
