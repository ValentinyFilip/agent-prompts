---
trigger: glob
globs: "**/*.md"
---

# Markdown Document Rules

These rules apply when I write or change a Markdown file. Antigravity loads this file
only for the paths in the frontmatter. Do not import this file from `GEMINI.md`.

## 1. Scope

1. This file controls the structure and the prose style of a Markdown file.
2. For a `.steering/` or `.specs/` file, the `steering-write` skill also applies. If the
   two conflict, obey the `steering-write` skill.
3. For a Caveman file (`.agent-local/`, or the compressed `*.md` of a dual-file pair),
   keep the structure rules in sections 2 to 4. Do not expand the prose.

## 1a. Prose Style

1. Write human-readable documents, `*.original.md` files, and code comments in
   pragmatic ASD-STE100. Invoke the `simple-english` skill one time per session first.
2. Use strict ASD-STE100 only if the user names STE or ASD-STE100.
3. Write `.agent-local/` files and compressed counterparts in Caveman shorthand. The
   rules are in `steering-write/references/compression.md`.
4. Do not apply a language style to code, identifiers, commands, paths, product
   names, configuration keys, API endpoints, quoted errors, or log messages.
5. Minimum rules if the skill is not available: one instruction for each procedural
   sentence, max 20 words. Max 25 words in a descriptive sentence. Condition before
   instruction. One term for one meaning. Active voice. No contractions, no semicolons.

## 2. Structure

1. Use one `#` heading at the top of the file. Frontmatter can come before it.
2. Do not skip a heading level. A `###` heading comes after a `##` heading.
3. Put one blank line before and after each heading, list, table, and code block.
4. Use `-` for unordered lists. Use `1.` for ordered steps.
5. Use a numbered list for procedural steps. Use one instruction in each step.

## 3. Code and References

1. Give each fenced code block a language tag, for example `bash`, `csharp`, `sql`,
   `yaml`, or `text`.
2. Put file paths, commands, identifiers, and configuration keys in inline code.
3. Use relative links for files in the same repository.
4. Do not change the text inside a code block when you edit the prose around it.

## 4. Tables

1. Use a table only for data that has the same fields in each row.
2. Keep the column count the same in each row.
3. Do not put a long paragraph in a table cell.

## 5. Verification

1. After a change, read the changed section again.
2. Make sure that each link target exists.
3. If the repository has a Markdown lint configuration, run that lint tool.
