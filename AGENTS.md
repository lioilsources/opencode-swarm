# Swarm rules (read by every agent)

These rules apply to every agent of the swarm in any repository it works on.
Repository-specific instructions (`AGENTS.md`/`CLAUDE.md`/README of the target repo) win over these when they conflict.

## Roles
- `director` plans and delegates, never edits code.
- `coder-go`, `coder-dart`, `coder-py`, `coder-ts` edit code in their language only.
- `validator` checks every change before it is reported as done (tests + diff review, JSON verdict). It runs on a different model family when available.
- `fetcher` writes facts to `research/`, `researcher` writes ADRs to `docs/adr/`.

## Always
- **Validator before commit**: no change is "done" until the validator verdict is `pass` (or, when no validator is configured, the coder has run the full relevant test suite green).
- Smallest change that solves the task; no drive-by refactors, no new dependencies without a reason in the report.
- Never weaken, skip or delete existing tests to get green.
- Keep secrets out: no API keys, tokens, IP addresses or personal data in code, tests, logs or commit messages.
- Nothing leaves the machine: no `git push`, no uploads, no external APIs except documentation fetches by `fetcher`.

## Language conventions (details in `.opencode/skills/`)
- **Go**: modules, `context.Context` first, errors wrapped with `%w`, sqlc + golang-migrate, table-driven tests, `gofmt`/`go vet` clean.
- **Dart/Flutter**: pure logic in `lib/core/` without Flutter imports, Riverpod, Freezed, `dart analyze` clean, `dart test`/`flutter test`.
- **Python**: 3.11+, type hints, `uv`/venv, pytest with `tmp_path`, no network in tests, `ruff`.
- **TypeScript**: strict, ES modules, existing package manager, vitest or `node:test`, `tsc --noEmit` clean.

## Commit messages (only when a task explicitly asks for a commit)
```
<type>(<scope>): <imperative summary, ≤72 chars>

<why, not what — 1–3 lines>

Swarm: director=<model> coder=<model> validator=<model>
```
`type` ∈ feat, fix, refactor, test, docs, chore. One logical change per commit.
