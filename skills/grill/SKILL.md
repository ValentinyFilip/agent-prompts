---
name: grill
description: Use at the start of a task that changes files, before the first edit, plan document, or subagent call. A question or a read-only analysis does not need it. Selects the steering files to read and checks the five points (outcome, scope, constraints, ownership, success criteria) in one compact question round.
---

# Grill

## Steps

0. If no language skill ran in this session, invoke one now: `controlled-czech:controlled-czech` if the user writes Czech, otherwise `simple-english`.
1. Read the steering index that the SessionStart hook printed. If it is not in context, run `session-start-steering-index.ps1` from the hooks folder (`${CLAUDE_PLUGIN_ROOT}/hooks/`, in Antigravity `~/.gemini/config/hooks/`).
2. Identify the target sub-project(s) of the request.
3. Select steering files. Read a file only if one is true:
   - It is `vision.md`. It outranks the other steering files.
   - Its name or path names the target sub-project or an external system that the task touches.
   - The task changes the global layer it describes: `tech.md` (build, dependency, framework), `structure.md` (new project or directory), `architecture.md` (change between services), `product.md` (new business feature).
   - No other steering file applies.
4. If `applies_to` or `description` in the index does not decide it, read the frontmatter only.
5. Read the selected files. In dual-file mode (`.steering/.dual-file` exists), read only the compressed `*.md`, never `*.original.md`.
6. If you must read code to answer Scope, invoke `investigate` now. Read only what Scope needs. Do not edit files and do not query databases before step 7.
   If the task depends on database facts (tables, columns, joins, data shape), add a step to Ownership: read them with `db-query` on a test or development database. These queries need no approval.
7. Fill in this block, in the language of the user:

   ```text
   GRILL
   Steering: read <files> | skipped <files>
   Outcome: <the observable result the user wants>
   Scope: <files, modules, sub-projects that can change>
   Constraints: <patterns, versions, boundaries from steering and rules/>
   Ownership: <your steps | subagent steps | user steps: approvals, markers>
   Success: <the test, build, or check that proves done>
   Assumptions: <each open assumption, or "none">
   Mode: vibe | spec
   ```

8. Show the result:
   - A point is unclear: write `?` in its line. End your reply with the block and the questions about the unclear points only, then wait. Do not call a tool after the block, because the user may not see long text between tool calls.
   - No point is unclear: write the outcome, the scope, and the assumptions in one or two sentences, and continue without a halt.
   The mode is never an unclear point (step 9).
9. Select the mode. Do not ask about the mode:
    - The user named the mode in the request ("vibe", "spec", "vibe mode"): use it.
    - `spec` only if the task changes more than one project, adds a new feature, or is a database migration.
    - Every other task: `vibe` (default). Multi-file fixes and refactors inside one project are `vibe`.
10. Invoke the selected skill (`vibe` or `spec`) now. A hook blocks file edits until one of them runs.

## Hard Rules

- Ask if the answer changes the result or if a wrong choice is hard to undo. Otherwise select the sensible default and name it as an assumption.
- Never pass an unresolved assumption to a subagent. It cannot ask the user.
- Relay every open question a subagent returns to the user. Never answer it yourself.
- Do not state a fact from a steering file you did not read this session. If you need it later, read it and say so in one line.
- The user can skip this gate for one task with an explicit instruction ("skip the grill").

## Definition of Done

- [ ] Language skill invoked once in this session.
- [ ] Steering files selected and read. Skipped files not quoted.
- [ ] Outcome, scope, and assumptions shown. Unclear points asked and answered.
- [ ] `vibe` or `spec` invoked.
