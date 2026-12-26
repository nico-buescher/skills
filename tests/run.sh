#!/usr/bin/env bash
# Runs one test scenario for one skill in one harness (Claude Code or Codex).
#
# Usage: tests/run.sh --model <name> [--effort <level>] <skill> <claude|codex> <scenario> [run-id]
#
# See tests/README.md for how to choose the model. The effort defaults to low.
#
# Each run gets an isolated HOME that contains only the skill under test and the scenario's own home
# files, so global instructions and other skills don't affect the result. The harness's login file is
# copied into that HOME for the run and deleted when it ends. Results go to $RESULTS_DIR (default:
# /var/tmp/skill-tests), outside the repo. Every run gets a new folder; nothing is deleted
# recursively. If the skill has a stubs/ folder, its stand-ins for other skills and commands are
# installed, the repo gets a local origin, and subagent tools and connectors are off. Agents run in
# bubblewrap (bwrap) with everything except the run's folder read-only.
set -uo pipefail

TESTS="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$TESTS")"
usage="Usage: tests/run.sh --model <name> [--effort <level>] <skill> <claude|codex> <scenario> [run-id]"
model='' effort=low args=()
while [ $# -gt 0 ]; do
  case $1 in
    --model) model=${2:-}; shift ;;
    --effort) effort=${2:-}; shift ;;
    -*) echo "Unknown option: $1" >&2; echo "$usage" >&2; exit 1 ;;
    *) args+=("$1") ;;
  esac
  shift
done
[ -n "$model" ] && [ -n "$effort" ] && [ ${#args[@]} -ge 3 ] || { echo "$usage" >&2; exit 1; }
skill=${args[0]} harness=${args[1]} scenario=${args[2]} run=${args[3]:-1}
case $harness in claude|codex) ;; *) echo "Unsupported harness: $harness" >&2; exit 1 ;; esac
results="${RESULTS_DIR:-/var/tmp/skill-tests}"
file="$TESTS/$skill/scenarios/$scenario.txt"
[ -f "$file" ] || { echo "No scenario: $file" >&2; exit 1; }
command -v bwrap > /dev/null || { echo "bwrap is required to protect your files" >&2; exit 1; }
mkdir -p "$results/$skill" || exit 1
out="$(mktemp -d "$(realpath "$results/$skill")/$harness-$scenario-$run.XXXXXX")" || exit 1

# Isolated HOME with only the skill under test and the scenario's own home files. The other harness's
# folder exists only if the scenario adds it.
H="$out/home"
mkdir -p "$H/.$harness" "$H/.agents/skills"
skill_dirs=("$H/.agents/skills")
[ "$harness" = claude ] && mkdir "$H/.claude/skills" && skill_dirs+=("$H/.claude/skills")
trap 'rm -f "$H/.claude/.credentials.json" "$H/.codex/auth.json"' EXIT
[ -d "$TESTS/$skill/homes/$scenario" ] && cp -r "$TESTS/$skill/homes/$scenario/." "$H/"
if [ "$harness" = claude ]; then
  cp "$HOME/.claude/.credentials.json" "$H/.claude/" 2>/dev/null
else
  cp "$HOME/.codex/auth.json" "$H/.codex/" 2>/dev/null
fi
for d in "${skill_dirs[@]}"; do cp -r "$REPO/skills/$skill" "$d/"; done

# Throwaway git repo: the skill's base fixture plus any per-scenario files
W="$out/work"
mkdir -p "$W"
cp -r "$TESTS/$skill/fixture/." "$W/"
[ -d "$TESTS/$skill/fixtures/$scenario" ] && cp -r "$TESTS/$skill/fixtures/$scenario/." "$W/"
# Settings of an agent session that starts this script must not reach the agent under test
unset "${!CLAUDE@}" "${!CODEX@}" AI_AGENT

# Your Git settings must not affect the test or redirect its push
unset $(git rev-parse --local-env-vars)
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
git -C "$W" init -q -b main && git -C "$W" add -A && git -C "$W" commit -qm init

# Stand-ins, so that a test doesn't start real reviews or use GitHub. The network stays open, because
# the agents need it to reach their models.
S="$TESTS/$skill/stubs"
claude_bin="$(command -v claude)" codex_bin="$(command -v codex)"
claude_flags=() codex_flags=()
if [ -d "$S" ]; then
  unset SSH_AUTH_SOCK GH_TOKEN GITHUB_TOKEN
  export PATH="$S/bin:$PATH" GH_LOG="$out/gh.log" TEST_ORIGIN="$out/origin.git"
  export GIT_SSH_COMMAND="$S/bin/ssh" GIT_SSH_VARIANT=ssh
  for d in "${skill_dirs[@]}"; do
    cp -r "$S/skills/." "$d/" || { echo "Setting up stubs failed" >&2; exit 1; }
  done
  touch "$GH_LOG" &&
    git init -q --bare -b main "$TEST_ORIGIN" &&
    git -C "$W" remote add origin git@github.com:example/greet.git &&
    git -C "$W" push -qu origin main &&
    git -C "$W" remote set-head origin main || { echo "Setting up stubs failed" >&2; exit 1; }
  claude_flags=(--strict-mcp-config --disallowedTools "Agent,Task,Workflow,RemoteTrigger")
  codex_flags=(--disable multi_agent --disable multi_agent_v2 --disable apps)
fi

# The agent can write only to this run's folder and a private /tmp, never to the real home
box=(bwrap --die-with-parent --unshare-pid --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp
     --bind "$out" "$out" --chdir "$W")  # Codex's own sandbox can't nest in this one, so it is off

# Records the Markdown files and links in the test HOME, such as global instructions
record_home() {
  (cd "$H" && find . -maxdepth 3 -name '*.md*' -not -path '*/skills/*' | sort | while read -r f; do
    if [ -L "$f" ]; then echo "=== $f -> $(readlink "$f")"; else echo "=== $f"; fi
    cat "$f" 2>/dev/null || echo "(missing)"
  done)
}
record_home > "$out/turn0.home"
bin="$claude_bin"; [ "$harness" = codex ] && bin="$codex_bin"
printf '%s\n' "harness: $harness, $("$bin" --version 2>/dev/null)" "model: $model" "effort: $effort" \
  > "$out/run.txt"

# One user turn per non-comment line
mapfile -t turns < <(grep -v '^#' "$file" | sed '/^$/d')
i=0
for t in "${turns[@]}"; do
  i=$((i+1))
  if [ "$harness" = claude ]; then
    args=(-p "$t" --model "$model" --effort "$effort" --permission-mode bypassPermissions
          --output-format stream-json --verbose "${claude_flags[@]}")
    [ $i -gt 1 ] && args+=(--continue)
    (HOME="$H" timeout 300 "${box[@]}" "$claude_bin" "${args[@]}" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err" || echo "turn $i failed: exit $?" >> "$out/run.txt"
  else
    cmd=(exec)
    [ $i -gt 1 ] && cmd=(exec resume --last)
    (HOME="$H" CODEX_HOME="$H/.codex" timeout 300 "${box[@]}" "$codex_bin" "${cmd[@]}" --json \
      -m "$model" --effort "$effort" "${codex_flags[@]}" --dangerously-bypass-approvals-and-sandbox \
      --skip-git-repo-check "$t" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err" || echo "turn $i failed: exit $?" >> "$out/run.txt"
  fi
  record_home > "$out/turn$i.home"
  [ -d "$S" ] && echo "--- end of turn $i" >> "$GH_LOG"
  git -C "$W" status --short > "$out/turn$i.status"
  git -C "$W" diff > "$out/turn$i.diff"
  git -C "$W" log --all --decorate --stat -p > "$out/turn$i.log"
done
# Claude reports the exact model, which matters when a family name such as "sonnet" was given
[ "$harness" = claude ] &&
  echo "exact model: $(grep -om1 '"model":"[^"]*"' "$out/turn1.jsonl" | head -1 | cut -d'"' -f4)" >> "$out/run.txt"

echo "$out"
