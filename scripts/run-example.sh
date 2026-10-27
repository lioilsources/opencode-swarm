#!/usr/bin/env bash
# Run one example task with the swarm in a throw-away copy and check it.
#
#   scripts/run-example.sh <example-dir> [--agent director] [--variant V] [--visible-tests] [--keep]
#   scripts/run-example.sh <example-dir> --expected      # self-test: check the reference solution
#   scripts/run-example.sh <example-dir> --starter       # self-test: starter must FAIL the checks
#
# Needs: opencode (>=1.19) on PATH (or $OPENCODE), env loaded from env/*.env,
# and the toolchain of the example (go / flutter / dart / python3+pytest / node>=23.6).
set -euo pipefail

SWARM="$(cd "$(dirname "$0")/.." && pwd)"
EX="$(cd "$1" && pwd)"; shift
AGENT=director VARIANT="" VISIBLE=0 KEEP=0 MODE=agent
while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent) AGENT="$2"; shift 2 ;;
    --variant) VARIANT="$2"; shift 2 ;;
    --visible-tests) VISIBLE=1; shift ;;
    --keep) KEEP=1; shift ;;
    --expected) MODE=expected; shift ;;
    --starter) MODE=starter; shift ;;
    *) echo "unknown arg $1" >&2; exit 2 ;;
  esac
done
OPENCODE="${OPENCODE:-opencode}"

W="$(mktemp -d "${TMPDIR:-/tmp}/swarm-$(basename "$EX")-XXXX")"
OUT="$W.out"; mkdir -p "$OUT"
cp -R "$EX/starter/." "$W/"
[[ $MODE == expected ]] && cp -R "$EX/expected/." "$W/"
[[ $VISIBLE == 1 ]] && { mkdir -p "$W/tests"; cp -R "$EX/tests/." "$W/tests/"; }

start=$(date +%s)
if [[ $MODE == agent ]]; then
  # Install the swarm into the copy exactly like a user would.
  cp -R "$SWARM/.opencode" "$SWARM/opencode.jsonc" "$SWARM/AGENTS.md" "$W/"
  (cd "$W" && git init -q && git add -A && git -c user.name=swarm -c user.email=swarm@localhost commit -qm starter)
  : "${SWARM_CODER_URL:?load an env preset first: set -a; source env/single-model.env; set +a}"
  export OPENCODE_DISABLE_AUTOUPDATE=1 OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1 OPENCODE_DISABLE_EXTERNAL_SKILLS=1
  args=(run --agent "$AGENT" --format json --auto --dir "$W")
  [[ -n $VARIANT ]] && args+=(--variant "$VARIANT")
  echo ">> opencode ${args[*]} <task.md>   (transcript: $OUT/transcript.jsonl)"
  "$OPENCODE" "${args[@]}" "$(cat "$EX/task.md")" > "$OUT/transcript.jsonl" 2> "$OUT/opencode.stderr" || true
  (cd "$W" && git add -A && git diff --cached --stat -- . ':!.opencode' ':!opencode.jsonc' ':!AGENTS.md' > "$OUT/diffstat.txt") || true
fi
agent_secs=$(( $(date +%s) - start ))

set +e
(cd "$W" && sh "$EX/check.sh" "$EX") > "$OUT/check.log" 2>&1
rc=$?
set -e

tokens=$(python3 - "$OUT/transcript.jsonl" <<'PY' 2>/dev/null || echo "?"
import json, sys
tin = tout = steps = 0
try:
    for line in open(sys.argv[1]):
        try: ev = json.loads(line)
        except ValueError: continue
        if ev.get("type") == "step_finish":
            t = ev["part"].get("tokens", {}); tin += t.get("input", 0); tout += t.get("output", 0); steps += 1
except FileNotFoundError:
    pass
print(f"in={tin} out={tout} steps={steps} (top-level session only)")
PY
)
status=$([[ $rc == 0 ]] && echo PASS || echo FAIL)
echo "$status  example=$(basename "$EX") mode=$MODE agent=$AGENT secs=$agent_secs tokens: $tokens"
echo "   workdir: $W   logs: $OUT"
tail -n 5 "$OUT/check.log" | sed 's/^/   | /'
[[ $KEEP == 1 || $MODE == agent ]] || rm -rf "$W"
if [[ $MODE == starter ]]; then [[ $rc != 0 ]]; else [[ $rc == 0 ]]; fi
