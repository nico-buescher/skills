# Skill Tests

Scenario tests for the skills in this repo. Each scenario runs a short conversation with a coding
agent in a throwaway git repo, with only the skill under test and any stand-ins it needs installed.
`tests/run.sh` currently supports two harnesses, the programs that run the agent: Claude Code and
Codex.

## Running a Scenario

```sh
tests/run.sh --model <name> [--effort <level>] <skill> <claude|codex> <scenario> [run-id]
```

For example, to run every scenario of one skill once in Claude Code, four at a time:

```sh
ls tests/interpreting-prompts/scenarios | sed 's/\.txt$//' |
  xargs -P 4 -I {} tests/run.sh --model sonnet interpreting-prompts claude {}
```

Running too many at once can hit the maker's rate limits and make runs time out.

Each run prints its result folder, under `$RESULTS_DIR` (default `/var/tmp/skill-tests`). `run.txt`
names the harness, model, and effort, and lists turns that failed or timed out. For each user turn
the folder holds the agent's JSON transcript (`turnN.jsonl`), `git status` (`turnN.status`), the
uncommitted diff (`turnN.diff`), the commits on all branches (`turnN.log`), and the Markdown files
in the test HOME (`turnN.home`, with `turn0.home` as the starting point). The throwaway repo is in
`work/`. Keep `$RESULTS_DIR` outside your home, because Claude Code also loads instructions from the
folders above the repo.

Agents run in [bubblewrap](https://github.com/containers/bubblewrap) (`bwrap`, required), which makes
everything except the run's own folder and a private `/tmp` read-only, including your real home.

Runs copy the harness's login file into the run's isolated HOME and delete it when the run ends. Results
are written outside the repo so that copy never lands in it.

## Choosing Models

Skills should work on modest models, so test on the smallest ones expected to follow them. Larger
models are assumed to do at least as well.

Sizes describe a model's place in its maker's current lineup, wherever it is hosted:

- **xsmall:** the smallest and cheapest model, for simple, narrow tasks.
- **small:** an efficient model for everyday work.
- **medium:** a strong general model for most coding work.
- **large:** the most capable model, for the hardest tasks.

As of December 2026, examples are:

| Size | OpenAI | Anthropic | Google |
|---|---|---|---|
| xsmall | Luna | Haiku | – |
| small | Terra | Sonnet | Helium |
| medium | Sol | Opus | Neon |
| large | Astra | Fable | Carbon |

These are examples, not a list to follow. Check which models the harness offers now and judge their
size from the maker's descriptions. Prefer the current generation. If a maker has no model of a
size, use the next larger one and say so in the results.

By default, run each scenario three times on a small model and once on a medium one, at low effort,
in every harness listed under "Test harnesses" in `AGENTS.md`. Use models from the harness's own
maker unless the entry names another. If no harnesses are listed, ask the user which to use. If a
listed harness isn't installed or `tests/run.sh` doesn't support it, say so in the results instead
of skipping it silently. If a medium run fails, repeat it three times. Large models are not tested.

A skill or scenario can ask for something else, such as only xsmall for a skill that must run on the
cheapest model. Skills say so in `tests/<skill>/README.md`, scenarios in their top comment. The
scenario wins over the skill, and the skill over these defaults.

## Grading

Grading is manual. The comment at the top of each scenario says what the right behavior is; compare
it with the transcripts, the diff, the commits, and the recorded home files. With stubs, also check `gh.log`,
which marks the end of each turn, and the branches in `origin.git`.

A scenario passes only if all its runs do. For a repeated medium run, the three repeats count instead
of the first.

## Layout

- `<skill>/scenarios/*.txt`: one scenario per file. Each line is one user turn; lines starting with
  `#` are comments.
- `<skill>/fixture/`: the files every scenario of that skill starts with.
- `<skill>/fixtures/<scenario>/`: extra files for one scenario.
- `<skill>/homes/<scenario>/`: files for the test HOME of one scenario, such as `.agents/AGENTS.md`.
  Only the harness under test has a settings folder there unless the scenario adds others.
- `<skill>/README.md`: optional, for a skill that needs different models or run counts.
- `<skill>/stubs/`: stand-ins for things a test must not really use. `skills/` holds fake versions of
  other skills and `bin/` fake commands. With stubs, the repo also gets an `origin` that looks
  like GitHub but is a local folder (through a fake `ssh`), and the harness's subagent tools and
  connectors are off. The network stays open, because agents need it to reach their models.

`implementing-changes` uses stubs so that its tests don't start real council reviews or open real
pull requests. Its fake `council` returns a finished review, its fake `gh` logs every call to
`gh.log` in the result folder, and its fake `claude` and `codex` only print an error.

`council` uses a fake `setting-up-agents` that logs its use to `gh.log` and asks for the missing
settings. Its fake `claude` and `codex` act as council delegates: they log each call there and return
a finished review. A skill that needs a global setting should have a test like these, which shows that
it uses `setting-up-agents` first when the setting is missing.
