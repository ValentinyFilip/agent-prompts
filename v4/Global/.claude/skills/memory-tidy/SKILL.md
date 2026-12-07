---
name: memory-tidy
description: Use when the user asks to clean up, tidy, shrink, or archive the .agent-local memory (activeContext.md, sessionProgress.md), or when the BOOT line says the index is truncated. Moves done items and closed work to .agent-local/archive/<date>/. Never deletes.
---

# Memory Tidy

Keeps `.agent-local/activeContext.md` and `.agent-local/sessionProgress.md` small. The SessionStart hook loads both files into each session. The archive is not loaded.

## Steps

1. Record the size of the two files.
2. Set the archive folder: `.agent-local/archive/<YYYY-MM-DD>/` (today).
3. Move the done items of `sessionProgress.md` with the script:

   ```bash
   python ~/.claude/skills/memory-tidy/scripts/archive_done.py .agent-local/sessionProgress.md .agent-local/archive/<YYYY-MM-DD>/sessionProgress.md
   ```

4. Read the rest of `sessionProgress.md`. Find sections that contain only closed work: no open item, no "Next" or "Blocked" text that still applies. If you are not sure that a section is closed, keep it.
5. Read `activeContext.md`. Find closed work: features marked DONE, merged, pushed and tagged, or replaced by a later entry. Keep the current focus, open features, parked features, and decisions that still apply.
6. Show the user the list of sections from steps 4 and 5, one line each. Then move them, word for word, to `activeContext.md` or `sessionProgress.md` in the archive folder. Append if the file exists.
7. Remove each pointer to the archive from the active files (for example "-> archive/...", "read only if needed").
8. Report the sizes before and after, and the archive folder.

## Hard Rules

- Never delete memory. Move it to the archive word for word.
- Do not read `.agent-local/archive/` in other tasks. Read it only if the user asks for a fact from it.
- Do not write a pointer to the archive in an active file. A pointer makes the next session read the archive.
- Do not change the text that you keep, except the removed pointers.

## Definition of Done

- [ ] Done items and closed sections are in `.agent-local/archive/<date>/`.
- [ ] Open items, current focus, and live decisions stay in the active files.
- [ ] No pointer to the archive in the active files.
- [ ] Sizes before and after reported.
