---
name: grill
description: Use at the start of every task, before the first edit, plan document, or subagent call. Selects the steering files to read and checks the five points (outcome, scope, constraints, ownership, success criteria) in one compact question round.
---

# Grill

## Steps

1. Read the steering index that the SessionStart hook printed. If it is not in context, run `~/.claude/hooks/session-start-steering-index.ps1`.
2. Identify the target sub-project(s) of the request.
3. Select steering files. Read a file only if one is true:
   - It is `vision.md`. It outranks the other steering files.
   - Its name or path names the target sub-project or an external system that the task touches.
   - The task changes the global layer it describes: `tech.md` (build, dependency, framework), `structure.md` (new project or directory), `architecture.md` (change between services), `product.md` (new business feature).
   - No other steering file applies.
4. If `applies_to` or `description` in the index does not decide it, read the frontmatter only.
5. Read the selected files. In dual-file mode (`.steering/.dual-file` exists), read only the compressed `*.md`, never `*.original.md`.
6. Write down an answer for each of the five points:
   1. Outcome: the observable result the user wants.
   2. Scope: files, modules, sub-projects that may change.
   3. Constraints: patterns, versions, boundaries (from steering and `rules/`).
   4. Ownership: which steps you do, which go to a subagent (review, broad exploration), which stay with the user (approvals, markers).
   5. Success criteria: the test, build, or check that proves done.
7. If every point is clear from the request, show them in one short block and continue.
8. If a point is unclear, ask about the unclear points only, in one message. Wait for the answer.
9. State each assumption that stays open, one line each.
10. Select the mode:
    - Multi-file feature, DB migration, complex logic: `spec`.
    - Small fix, styling, single-file edit: `vibe`.
    - Unclear: ask "Spec or Vibe?".

## Hard Rules

- Never pick a requirement for the user. Ask.
- Never pass an unresolved assumption to a subagent. It cannot ask the user.
- Relay every open question a subagent returns to the user. Never answer it yourself.
- Do not state a fact from a steering file you did not read this session. If you need it later, read it and say so in one line.
- The user can skip this gate for one task with an explicit instruction ("skip the grill").

## Definition of Done

- [ ] Steering files selected and read; skipped files not quoted.
- [ ] Five points stated, or asked and answered.
- [ ] Open assumptions listed.
- [ ] Mode selected (`spec` or `vibe`).
