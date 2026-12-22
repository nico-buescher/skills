#!/usr/bin/env bash
# Runs one test scenario for one skill with Claude Code or Codex.
#
# Usage: tests/run.sh <skill> <claude|codex> <scenario> [run-id]
#
# Each run gets an isolated HOME that contains only the skill under test, so global instructions
# and other skills don't affect the result. Your Claude and Codex login files are copied into that
# HOME for the run and deleted when it ends. Results go to $RESULTS_DIR (default:
# ${TMPDIR:-/tmp}/skill-tests), outside the repo. Every run gets a new folder; nothing is deleted
# recursively. Agents run in bubblewrap (bwrap) with everything except that folder read-only.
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
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
git -C "$W" init -q && git -C "$W" add -A && git -C "$W" commit -qm init

# The agent can write only to this run's folder and a private /tmp, never to the real home
box=(bwrap --die-with-parent --unshare-pid --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp
     --bind "$out" "$out" --chdir "$W")  # Codex's own sandbox can't nest in this one, so it is off

# One user turn per non-comment line
mapfile -t turns < <(grep -v '^#' "$file" | sed '/^$/d')
i=0
for t in "${turns[@]}"; do
  i=$((i+1))
  if [ "$agent" = claude ]; then
    args=(-p "$t" --model "${CLAUDE_MODEL:-claude-opus-5-5}" --permission-mode bypassPermissions
          --output-format stream-json --verbose)
    [ $i -gt 1 ] && args+=(--continue)
    (HOME="$H" timeout 120 "${box[@]}" claude "${args[@]}" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err"
  else
    cmd=(exec)
    [ $i -gt 1 ] && cmd=(exec resume --last)
    (HOME="$H" CODEX_HOME="$H/.codex" timeout 120 "${box[@]}" codex "${cmd[@]}" --json \
      --dangerously-bypass-approvals-and-sandbox --skip-git-repo-check "$t" < /dev/null) \
      > "$out/turn$i.jsonl" 2> "$out/turn$i.err"
  fi
  git -C "$W" status --short > "$out/turn$i.status"
  git -C "$W" diff > "$out/turn$i.diff"
done

echo "$out"
