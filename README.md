# opencode-swarm

> **CZ:** Konfigurace [OpenCode](https://opencode.ai) pro „coding swarm“ běžící čistě na lokálních modelech
> (vLLM na vlastní GPU). Ředitel rozdělí úlohu, jazykoví kodéři ji naprogramují, validátor na jiném
> modelu ji zkontroluje. Kód ani prompty neopustí firmu. Návod níže: swarm za 10 minut.

A ready-to-copy OpenCode setup that turns one (or two) self-hosted models into a small team of agents:

```
                       ┌──────────────┐
            task  ───▶ │   director   │  plans, delegates, never edits code
                       └──────┬───────┘
          ┌─────────┬─────────┼──────────┬──────────────┬─────────────┐
          ▼         ▼         ▼          ▼              ▼             ▼
      coder-go  coder-dart coder-py  coder-ts      validator      fetcher / researcher
      (edit + run tests, one language,           (tests + diff     (docs → research/*.md,
       own skill with conventions)                review, JSON      ADR → docs/adr/)
                                                  verdict, other
                                                  model family)
```

| Agent | mode | default model | can | cannot |
|---|---|---|---|---|
| `director` | primary | coder model | read, `git status/diff/log`, `task` → any subagent | edit, bash, web |
| `coder-go` / `coder-dart` / `coder-py` / `coder-ts` | subagent | coder model | edit, bash (tests, build), its skill | push/commit, web, sub-delegation |
| `validator` | subagent | **aux model** (different family) | bash (tests, linters), read | edit, git mutations |
| `fetcher` | subagent | aux model | webfetch, read, write `research/*` | bash, edit code |
| `researcher` | subagent | aux model (thinking on) | read, webfetch, write `docs/adr/*` | bash, edit code |

Skills (`.opencode/skills/`, loaded on demand): `go-backend` (sqlc, golang-migrate, httptest), `flutter-app`
(Riverpod, Freezed, pure-Dart core, FFI), `python-ml` (uv, pytest), `ts-web` (strict TS, vitest/node:test),
`release-mobile` (version bump → store build checklist). Global rules live in `AGENTS.md`.

## Swarm in 10 minutes

**1. Serve a coder model with tool calling** (one 48 GB GPU is enough):

```bash
vllm serve Qwen/Qwen3-Coder-30B-A3B-Instruct-FP8 --served-model-name qwen3-coder \
  --max-model-len 65536 --kv-cache-dtype fp8 --enable-prefix-caching \
  --enable-auto-tool-choice --tool-call-parser qwen3_coder --port 8003
```

Tool calling is mandatory: without `--enable-auto-tool-choice` vLLM rejects OpenCode's requests.
OpenCode's system prompt + tool schemas are ~7–8k tokens per agent turn, so give the server ≥ 32k context.

**2. Install OpenCode** (≥ 1.19): `npm i -g opencode-ai` — or, without Node, unpack the platform
binary: `curl -sL https://registry.npmjs.org/opencode-linux-x64/-/opencode-linux-x64-1.19.4.tgz | tar xz` → `package/bin/opencode`.

**3. Drop the swarm into your project:**

```bash
git clone <this repo> ~/opencode-swarm
cd your-project
cp -R ~/opencode-swarm/.opencode ~/opencode-swarm/opencode.jsonc .
cat ~/opencode-swarm/AGENTS.md >> AGENTS.md        # or keep your own and reference it
```

**4. Point it at your server** (no keys or hosts are stored in the repo — everything is env):

```bash
export SWARM_HOST=gpu-box.internal                # wherever vLLM runs; default 127.0.0.1
set -a; source ~/opencode-swarm/env/single-model.env; set +a
opencode models vllm                              # → vllm/coder
```

**5. Run it:**

```bash
opencode                                          # TUI, the director is the default agent
opencode run --agent director "Add a --dry-run flag to cmd/sync and test it"
```

Inside the TUI you can also talk to a specialist directly: `@coder-go fix the failing test in internal/db`.

**6. Try an example** (throw-away copy, hidden tests, prints PASS/FAIL + tokens):

```bash
~/opencode-swarm/scripts/run-example.sh ~/opencode-swarm/examples/03-python-etl
```

## Model presets (`env/*.env`)

All endpoints and model names are environment variables used by `opencode.jsonc`
(`{env:SWARM_CODER_URL}`, `{env:SWARM_CODER_MODEL}`, …), so the agent files never change:

| preset | coder / director | validator / researcher / fetcher | when |
|---|---|---|---|
| `single-model.env` | Qwen3-Coder-30B-A3B @ :8003 | same model, same server | one GPU (L40S 48 GB, RTX 6000, A100 40 GB) |
| `split-models.env` | Qwen3-Coder-30B-A3B @ :8003 | Qwen3-32B @ :8000 (other family) | two GPUs / two hosts — the "diversity beats strength" setup |
| `devstral.env` | Devstral-Small-2507 | same | coder-model experiment |
| `smoke-4k.env` | Qwen3-30B-A3B via `scripts/toolshim.py` | same | wiring test against a 4k-context server without a tool parser |

Why not two models on one 48 GB card? Qwen3-Coder-30B FP8 needs ~32 GB of weights plus KV cache, Qwen3-32B
another ~33 GB (FP8) / ~20 GB (AWQ) — they do not fit together with useful context. On a single GPU use
`single-model.env` (validator = same model, different prompt and permissions — still catches a lot), or run the
aux model on a second machine and set `SWARM_AUX_HOST`.

Thinking on/off for hybrid models (Qwen3-32B/8B) is a model **variant** (`think` / `nothink`), set per agent
(`variant:` in the frontmatter) or per run (`opencode run --variant think`). Models that ignore
`chat_template_kwargs` (Qwen3-Coder, Devstral) are unaffected.

## Format notes (OpenCode 1.19.x, verified against the runtime, not only the docs)

- Agents are `.opencode/agents/<name>.md`; frontmatter keys honoured by the runtime:
  `description, mode, model, variant, steps, permission, color, hidden, disable, temperature, top_p, options`.
  The body is the system prompt (it **replaces** OpenCode's default provider prompt).
- Use **`permission`** (singular, map form). The V2 rule-array **`permissions`** already appears in the published
  JSON schema, but 1.19 silently routes unknown frontmatter keys into model `options`, i.e. it would be sent to the
  model server and **not enforced**. Legacy `tools:` and `maxSteps` are deprecated — not used here.
- Sub-agents are called through the built-in `task` tool (`subagent_type: "coder-go"`) or by `@name` in the TUI;
  `permission.task` restricts which ones an agent may call (denied ones disappear from the tool description).
- Skills: `.opencode/skills/<name>/SKILL.md` with `name` + `description` frontmatter; `permission.skill` scopes
  them per agent.
- `{env:VAR}` substitution is textual, so it also works for numbers (`"context": {env:SWARM_CODER_CTX}`).
- Sampling parameters live in the model's `options` in `opencode.jsonc` (sent as extra body fields to vLLM),
  not in agent frontmatter.
- Hermetic runs: set `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT=1 OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1
  OPENCODE_DISABLE_EXTERNAL_SKILLS=1` — otherwise OpenCode also injects the host user's `~/.claude/CLAUDE.md` and
  `~/.claude/skills`. `opencode run` reads stdin when it is not a TTY: redirect `< /dev/null` in scripts.
- On a context overflow OpenCode compacts and retries indefinitely — always wrap batch runs in a wall-clock timeout.

## Examples

| example | language | what the swarm builds | check |
|---|---|---|---|
| `01-go-notes-sqlc` | Go | JSON notes service: sqlc-style queries, embedded migrations, validation | `go test` (httptest + SQLite) |
| `02-flutter-rating-widget` | Flutter | `RatingStars` widget + demo screen | `flutter test` (widget tests) |
| `03-python-etl` | Python | CSV → cleaned orders → EUR → monthly aggregates + CLI | `pytest` |
| `04-ts-cli` | TypeScript | `wordfreq` CLI on Node's native TS support | `node --test` |
| `05-dart-ffi` | Dart | `dart:ffi` binding to a small C CRC-32 library + pure-Dart reference | `dart test` |

Each has `task.md` (what the agent sees), `starter/` (initial code), `tests/` (hidden acceptance tests copied in
after the run), `expected/` (a reference solution) and `check.sh`. `scripts/run-example.sh <dir> --expected` /
`--starter` self-test the examples (reference passes, starter fails).

## Benchmark

The swarm is benchmarked on 25 real tasks from public `lioilsources` repositories (reverse-applied historic
commits with their tests) in six configurations: {solo coder, director + coder, full swarm} × {with, without
validator}. Harness and task set live in the `tmobile-sandbox` repository (`uc15/bench/`).

## Security model

- Nothing is sent anywhere but your model endpoint (`share: disabled`, `autoupdate: false`); `fetcher` is the
  only agent with web access, and only for documentation.
- `git push`, `git remote`, `sudo` are denied globally; coders cannot commit; the validator cannot edit.
- No hosts, keys or tokens in the repo — everything comes from env presets you load locally.
