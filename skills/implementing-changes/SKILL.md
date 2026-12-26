---
name: implementing-changes
description: "You MUST use this skill before editing files in a project whose AGENTS.md says it uses the pull request workflow. Do not use it in projects without that setting. Core rule: once the scope is settled, do the work on a branch, get it reviewed, and open a pull request without asking."
---

# Implementing Changes

The pull request setting in AGENTS.md is standing permission to commit, push a branch, and open a
pull request for settled work, but not to merge or force-push. If the work outgrows the settled
scope, stop and propose the change.

1. **Do the work.** Branch from the latest default branch, unless the work belongs to an open pull
   request. Report unrelated problems instead of fixing them. Test the change.
2. **Get it reviewed.** Before pushing, use the council skill. Only for a trivial change, such as a
   typo fix, check the diff yourself instead.
3. **Create the pull request, or update the open one.** Follow the project's template if it has one.
   Otherwise say why the change is needed, what changed, and how it was tested, including anything
   that failed or was skipped. Give the user the link.

   End the description with a line naming the model, effort level, and harness, such as "Claude Opus
   5.6 (medium) in Claude Code". Give the exact model version, but no harness version. Check your
   environment variables, harness, and session logs for the model and effort. Leave out what you
   can't confirm.
