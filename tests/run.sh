#!/usr/bin/env bash
# Runs one test scenario for one skill with Claude Code or Codex.
#
# Usage: tests/run.sh <skill> <claude|codex> <scenario> [run-id]
#
# Each run gets an isolated HOME that contains only the skill under test, so global instructions
# and other skills don't affect the result. Your Claude and Codex login files are copied into that
# HOME for the run and deleted when it ends. Results go to $RESULTS_DIR (default:
# ${TMPDIR:-/tmp}/skill-tests), outside the repo. Every run gets a new folder; nothing is deleted
# recursively. If the skill has a stubs/ folder, its stand-ins for other skills and commands are
# installed, the repo gets a local origin, and subagent tools and connectors are off. Agents run in
# bubblewrap (bwrap) with everything except the run's folder read-only.
set -uo pipefail

TESTS="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$TESTS")"
skill=$1 agent=$2 scenario=$3 run=${4:-1}
results="${RESULTS_DIR:-${TMPDIR:-/tmp}/skill-tests}"
file="$TESTS/$skill/scenarios/$scenario.txt"
[ -f "$file" ] || { echo "No scenario: $file" >&2; exit 1; }
command -v bwrap > /dev/null || { echo "bwrap is required to protect your files" >&2; exit 1; }
mkdir -p "$results/$skill" || exit 1
out="$(mktemp -d "$(realpath "$results/$skill")/$agent-$scenario-$run.XXXXXX")" || exit 1

# Isolated HOME with only the skill under test
H="$out/home"
mkdir -p "$H/.claude/skills" "$H/.codex" "$H/.agents/skills"
trap 'rm -f "$H/.claude/.credentials.json" "$H/.codex/auth.json"' EXIT
cp "$HOME/.claude/.credentials.json" "$H/.claude/" 2>/dev/null
cp "$HOME/.codex/auth.json" "$H/.codex/" 2>/dev/null
cp -r "$REPO/skills/$skill" "$H/.claude/skills/"
cp -r "$REPO/skills/$skill" "$H/.agents/skills/"

# Throwaway git repo: the skill's base fixture plus any per-scenario files
W="$out/work"
mkdir -p "$W"
cp -r "$TESTS/$skill/fixture/." "$W/"
[ -d "$TESTS/$skill/fixtures/$scenario" ] && cp -r "$TESTS/$skill/fixtures/$scenario/." "$W/"
# Settings of an agent session that starts this script must not reach the agent under test
claude_model="${CLAUDE_MODEL:-claude-opus-5-5}"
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
  cp -r "$S/skills/." "$H/.claude/skills/" &&
    cp -r "$S/skills/." "$H/.agents/skills/" &&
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

# One user turn per non-comment line
mapfile -t turns < <(grep -v '^#' "$file" | sed '/^$/d')
i=0
for t in "${turns[@]}"; do
  i=$((i+1))
  if [ "$agent" = claude ]; then
    args=(-p "$t" --model "$claude_model" --permission-mode bypassPermissions
          --output-format stream-json --verbose "${claude_flags[@]}")
    [ $i -gt 1 ] && args+=(--continue)
    (HOME="$H" timeout 300 "${box[@]}" "$claude_bin" "${args[@]}" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err"
  else
    cmd=(exec)
    [ $i -gt 1 ] && cmd=(exec resume --last)
    (HOME="$H" CODEX_HOME="$H/.codex" timeout 300 "${box[@]}" "$codex_bin" "${cmd[@]}" --json \
      "${codex_flags[@]}" --dangerously-bypass-approvals-and-sandbox --skip-git-repo-check "$t" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err"
  fi
  git -C "$W" status --short > "$out/turn$i.status"
  git -C "$W" diff > "$out/turn$i.diff"
  git -C "$W" log --all --decorate --stat -p > "$out/turn$i.log"
done

echo "$out"
