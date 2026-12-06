---
name: formatting-headings
description: "You MUST use this skill whenever you write or edit a title or heading: Markdown headings, issue, PR, and discussion titles, document titles, and UI labels. Also use it before writing a commit message, which is not a heading. Core rule: unless the project has its own casing style, use Chicago headline style for titles and headings, and keep commit messages in sentence case, lowercase after a type prefix."
---

# Formatting Headings

Use the project's casing style if it has one (a linter, CONTRIBUTING.md, or consistent history); PR
titles follow its commit subjects. Otherwise write titles and headings in Chicago headline style.
Commit messages, branch names, and body text are not headings: keep them in sentence case, with the
word after a type prefix lowercase, as in `feat: add council skill`.

Capitalize the first and last word, the first word after a colon, and every major word, including
short verbs ("Is", "Be") and subordinating conjunctions ("If", "That", "Because"). Lowercase
articles, "and", "but", "for", "or", "nor", prepositions of any length, and "to" and "as", unless a preposition
belongs to a phrasal verb, acts as an adverb or adjective, or starts a clause ("Setting Up Polkit",
"How to Log In to the Server", "What Changed After We Upgraded", but "What to Do about It"). Treat each part of a hyphenated
word the same way ("Step-by-Step", "Built-In"), but lowercase the part after a prefix that can't
stand alone ("Re-enable"). Never recase code, file names, self-cased names (`npm`, iPhone, macOS),
or prefixes like `fix(server):`.
