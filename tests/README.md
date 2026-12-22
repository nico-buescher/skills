# Skill Tests

Scenario tests for the skills in this repo. Each scenario runs a short conversation with Claude Code
or Codex in a throwaway git repo, with only the skill under test installed.

## Running a Scenario

```sh
tests/run.sh <skill> <claude|codex> <scenario> [run-id]
```

For example, to run every scenario of one skill on both agents in parallel:

```sh
for a in claude codex; do
  for f in tests/interpreting-prompts/scenarios/*.txt; do
    tests/run.sh interpreting-prompts "$a" "$(basename "$f" .txt)" &
  done
done
wait
```

Each run prints its result folder, under `$RESULTS_DIR` (default `${TMPDIR:-/tmp}/skill-tests`). For
each user turn it holds the agent's JSON transcript (`turnN.jsonl`), `git status` (`turnN.status`),
and the diff (`turnN.diff`). The throwaway repo is in `work/`.

Agents run in [bubblewrap](https://github.com/containers/bubblewrap) (`bwrap`, required), which makes
everything except the run's own folder and a private `/tmp` read-only, including your real home.

Runs copy your Claude and Codex login files into the run's isolated HOME and delete them when the run
ends. Results are written outside the repo so those copies never land in it.

## Grading

Grading is manual. The comment at the top of each scenario says what the right behavior is; compare
it with the transcripts and the diff.

## Layout

- `<skill>/scenarios/*.txt`: one scenario per file. Each line is one user turn; lines starting with
  `#` are comments.
- `<skill>/fixture/`: the files every scenario of that skill starts with.
- `<skill>/fixtures/<scenario>/`: extra files for one scenario.
