# Skill Tests

Scenario tests for the skills in this repo. Each scenario runs a short conversation with Claude Code
or Codex in a throwaway git repo, with only the skill under test and any stand-ins it needs
installed.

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
the uncommitted diff (`turnN.diff`), and the commits on all branches (`turnN.log`). The
throwaway repo is in `work/`.

Agents run in [bubblewrap](https://github.com/containers/bubblewrap) (`bwrap`, required), which makes
everything except the run's own folder and a private `/tmp` read-only, including your real home.

Runs copy your Claude and Codex login files into the run's isolated HOME and delete them when the run
ends. Results are written outside the repo so those copies never land in it.

## Grading

Grading is manual. The comment at the top of each scenario says what the right behavior is; compare
it with the transcripts, the diff, and the commits. With stubs, also check `gh.log` and
the branches in `origin.git`.

Run each scenario three times on both agents. It passes only if all three runs do.

## Layout

- `<skill>/scenarios/*.txt`: one scenario per file. Each line is one user turn; lines starting with
  `#` are comments.
- `<skill>/fixture/`: the files every scenario of that skill starts with.
- `<skill>/fixtures/<scenario>/`: extra files for one scenario.
- `<skill>/stubs/`: stand-ins for things a test must not really use. `skills/` holds fake versions of
  other skills and `bin/` fake commands. With stubs, the repo also gets an `origin` that looks
  like GitHub but is a local folder (through a fake `ssh`), and the agents' subagent tools and
  connectors are off. The network stays open, because agents need it to reach their models.

`implementing-changes` uses stubs so that its tests don't start real council reviews or open real
pull requests. Its fake `council` returns a finished review, its fake `gh` logs every call to
`gh.log` in the result folder, and its fake `claude` and `codex` only print an error.
