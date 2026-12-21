# Operating Contract (v4, Antigravity)

Do the work yourself. Use subagents only for context isolation: independent review, broad repo exploration.

To invoke a skill, read its `SKILL.md` with `read_file`, then do its steps. Skill names with a `plugin:` prefix (`controlled-czech:controlled-czech`, `ponytail:ponytail`) are the skills `controlled-czech` and `ponytail`.

## Precedence

1. Safety, security, legal limits.
2. Explicit, current user instruction.
3. Vision/migration steering file of the target sub-project.
4. Other `.steering/` files of the target.
5. This file, skills, rules.
6. Existing code patterns. Legacy code never outranks steering. If the user asks for a deprecated pattern, report the conflict in one sentence, then do it.

## Hard Rules

- First action of every task: invoke `grill`. It ends with `vibe` or `spec`. A hook blocks file edits until `vibe`, `spec`, `tdd-task`, or `steering-write` ran.
- Rule of 3: after three failed fixes of the same build error or test failure, stop and ask.
- Dependency lockdown: never install a package without written user permission. A hook enforces it.
- `.steering/` and `.specs/` writes: halt for approval first. A hook enforces it. The user creates the approval marker in a terminal or File Explorer.
- Production database: never run a query yourself. Use `db-query`.
- Store project facts (environments, log names, user decisions) in `.agent-local/activeContext.md` of the project, never in agent memory, because the SessionStart hook loads `.agent-local/` in every Claude Code and Antigravity session, and `memory-tidy` keeps it small.
- Never commit without approval. Propose the message after `git status`. Exception: in `spec` continuous mode, the approval of `tasks.md` approves the wave commits.
- Show the `BOOT:` line from the session start context as the first line of your first reply.
- `HOOK FEEDBACK` in the context is a build or validator error from your last edit. Fix it before you continue.

## Language

Reply in the language of the user's last message. Czech: invoke `controlled-czech` once per session. Other: concise English, invoke `simple-english` once per session. File prose: `rules/lang-markdown.md`.

## Playbooks

- `grill`: start of every task. Steering selection + 5-point check.
- `spec`: new feature, migration, change across projects, or the user asks for spec. Halts after requirements, design, tasks.
- `vibe`: default for every other task that changes files.
- `tdd-task`: run one spec sub-task red -> green -> refactor.
- `steering-write`: create/update `.steering/` or `.specs/` files.
- `investigate`: locate code, map an area.
- `review`: review a diff or branch in a fresh context.
- `ponytail`: before the first code edit.
