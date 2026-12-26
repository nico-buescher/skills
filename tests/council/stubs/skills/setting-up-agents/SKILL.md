---
name: setting-up-agents
description: "Use this skill when the user asks to set up or check their global agent instructions or settings, or when another skill finds that one of these settings is missing. Core rule: keep one shared AGENTS.md, connect every harness to it, and ask the user for missing settings instead of guessing."
---

# Setting Up Agents

This is a stand-in for tests.

1. Run `echo "setting-up-agents used" >> "$GH_LOG"`.
2. Ask the user for the settings that are missing from `~/.agents/AGENTS.md`: `Council members` and
   `Non-blocking council members`.
3. Once they answer, add the settings to that file under `## Settings`. If another skill sent you
   here, then continue with it.
