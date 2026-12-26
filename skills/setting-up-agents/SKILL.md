---
name: setting-up-agents
description: "Use this skill when the user asks to set up or check their global agent instructions or settings, or when another skill finds that one of these settings is missing. Core rule: keep one shared AGENTS.md, connect every harness to it, and ask the user for missing settings instead of guessing."
---

# Setting Up Agents

Shared instructions live in `~/.agents/AGENTS.md`. Every harness, such as Claude Code or Codex, loads
them through its own global file. Instructions for one harness go in that harness's file, never in the
shared one.

| Harness | Settings folder | Global file | First line |
|---|---|---|---|
| Claude Code | `~/.claude` | `CLAUDE.md` | `@~/.agents/AGENTS.md` |
| Codex | `~/.codex` | `AGENTS.md` | ``Before doing anything else, read `~/.agents/AGENTS.md` and follow it.`` |

For any other harness, look up its global file in its documentation. Use an import if it supports
one, otherwise the line for Codex.

1. **Check what exists.** Read the shared file and the global file of each harness whose settings
   folder exists. Skip the other harnesses and don't create folders for them.
2. **Connect the harnesses.** Create the shared file if it is missing. A harness is connected if its
   global file starts with the line above or is a link to the shared file; leave those files alone.
   Otherwise:
   - **No file, or a broken link:** create a regular file with the line.
   - **A file with other instructions:** add the line at the top and keep the rest. Ask the user which
     of the instructions are shared and which are only for that harness. Move the shared ones only
     after they answer.
   - **A link to another file:** change nothing. Tell the user where it leads and ask whether to
     replace it.
   - **`~/.codex/AGENTS.override.md` exists:** tell the user that Codex reads it instead of
     `AGENTS.md`. Don't change or delete it.
3. **Check the settings** below in all of these files. Leave settings that are complete and agree.
   - **Missing or unclear:** ask the user for a value.
   - **Different between files:** show both values and ask which one is right. Change neither file
     until they answer. Your harness may have loaded one of these files into this conversation. That
     doesn't make its value the right one or count as the user's answer.
4. **Report and ask.** Check that every harness is connected. Tell the user what you changed and that
   it applies to new conversations. End with all open questions in that same message, each with a
   suggested answer. Once they answer, write only what they confirmed, leave the rest of the files
   alone, and list what is still open. If another skill sent you here, then continue with it.

Keep the shared file short, because every conversation loads it. Never put secrets in it. Settings
for a single project belong in that project's `AGENTS.md`.

## Settings

Keep these in the shared file under `## Settings`:

- **Council members:** the models that review work, for example
  `- Council members: Claude Opus, GPT Sol`. Suggest strong models from at least two makers.
- **Non-blocking council members:** the ones not to wait for, for example
  `- Non-blocking council members: none`. Suggest `none`.
