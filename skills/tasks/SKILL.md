---
name: tasks
description: Use for the user's task list across all projects - add a task or a ticket, show what to do today or in one project, change a status or a due date, close a task. Use when the user says "add a task", "what do I have to do", "co mám dělat", "přidej úkol", or "hotovo" with a ticket number. Not for the steps of the current work, those are in .agent-local/sessionProgress.md.
---

# Tasks

One list for all projects: `~/.agent-local/tasks.md`. It loads only through this skill. The project codes and paths are in `~/.claude/rules/projects.md`.

## Format

```markdown
# Tasks

## HSTD.324.HIS

- [ ] HDIT202651703 Vyřazování sklepů | waiting: klient | due: 2027-01-07 | added: 2026-12-22
```

- The heading is a code from `projects.md`. A task without a project is under `## Other`.
- Fields after the text: `doing` or `waiting: <who or what>` (none = not started), `due: YYYY-MM-DD` (only if the user gave a date), `added: YYYY-MM-DD`.
- Write the text in the language of the user, one line for each task. No personal data of clients or tenants, no passwords.

## Steps

1. Read `~/.agent-local/tasks.md`. If it does not exist, create it at the first task.
2. Do what the user asked:
   - **Add:** match the project with `projects.md`. If the words fit more than one code or no code, ask which one. If the ticket number is already in the list, update that line.
   - **Show:** overdue first, then by due date, then `doing`, then the rest, `waiting` last. For one project, a customer prefix is enough: `HSTD` shows all `HSTD.*` codes. For "today", show overdue tasks, tasks due in the next three days, and `doing`.
   - **Change:** edit only the line of that task.
   - **Close:** move the line, ticked and with `done: YYYY-MM-DD`, to `~/.agent-local/archive/tasks-<year>.md` under the same heading. Never delete a task.
3. If the user asks about open work inside the projects, count the `- [ ]` lines in `.agent-local/sessionProgress.md` of each path in `projects.md`. Show the numbers. Do not copy the items to the list.
4. Reply with the changed line or the list. Do not start the work on a task unless the user asks for it.

## Definition of Done

- [ ] The project code exists in `projects.md`, or the task is under `Other`.
- [ ] No task deleted, no due date invented.
