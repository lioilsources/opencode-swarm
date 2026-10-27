---
name: ts-web
description: TypeScript conventions for CLIs, web frontends (SvelteKit/React) and Node services — strict tsc, ES modules, vitest or node:test, existing package manager. Use when writing or changing TypeScript or JavaScript.
---
# TypeScript conventions

## Tooling
- Package manager = the lockfile in the repo (`pnpm-lock.yaml` → pnpm, `package-lock.json` → npm, `bun.lockb` → bun). Do not add a second one.
- `tsconfig` strict mode; never silence errors with `any`/`@ts-ignore` — narrow types instead.
- ES modules (`"type": "module"`), `node:` prefix for builtins (`node:fs/promises`).
- Node ≥ 22 can run `.ts` directly (`node --experimental-strip-types`, default in newer Node) — fine for small CLIs without a build step.

## Code
- Small pure functions, exported types for public shapes, `readonly` where possible.
- CLIs: parse `process.argv.slice(2)` (or `node:util` `parseArgs`), exit codes: 0 ok, 1 runtime error, 2 usage error; errors to stderr.
- Frontend: components small and typed props; data fetching in loaders/hooks, not in markup.

## Tests
- vitest (`npx vitest run`) if configured, otherwise `node --test` with `node:assert/strict`.
- Test files next to code (`x.test.ts`) or in `tests/`; no network.
- Always finish with `npx tsc --noEmit` (if tsconfig exists) + tests.
