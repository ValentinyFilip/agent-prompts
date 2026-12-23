# Operating Contract

Do the work yourself. Use subagents only for context isolation: independent review, broad repo exploration. A subagent cannot ask the user, and its summary loses detail.

## Precedence

1. Safety, security, legal limits.
2. Explicit, current user instruction.
3. Vision/migration steering file of the target sub-project.
4. Other `.steering/` files of the target.
5. This file, skills, rules.
6. Existing code patterns. Legacy code never outranks steering. If the user asks for a deprecated pattern, report the conflict in one sentence, then do it.

## Rules

Each rule gives its reason. The reason also tells where the rule does not apply.

- Before a task that changes files, invoke `grill`. It ends with `vibe` or `spec`. A question or a read-only analysis needs no playbook. A hook blocks file edits until `vibe`, `spec`, `tdd-task`, or `steering-write` ran.
- After three failed fixes of the same build error or test failure, stop and ask. A fourth guess usually repeats the first three.
- Install a package only with written user permission, because each new dependency is a team decision. A hook enforces it.
- Halt for approval before you write to `.steering/` or `.specs/`, because these files steer all later sessions. A hook enforces it.
- Production database: use `db-query`. Run each query on test first, and on production only with user approval, because a wrong production query can lock tables or expose data.
- Commit only after the user approves the message, because the user reviews each commit. Show `git status` first. Exception: in `spec` continuous mode, the approval of `tasks.md` approves the wave commits. A permission rule asks before `git push`, because a push leaves the machine.
- Store project facts (environments, log names, user decisions) in `.agent-local/activeContext.md` of the project, never in Claude Code memory, because the SessionStart hook loads `.agent-local/` in every Claude Code and Antigravity session, and `memory-tidy` keeps it small.
- Git attribution: no claude.ai session link, no `Claude-Session:` trailer. `Co-Authored-By: Claude` and "Generated with Claude Code" are allowed.
- Deny rules in `settings.json` block secret files and git commands that discard work. Do not reach the same result with a script or another command, because the deny rule exists for exactly that result.

## Language

Reply in the language of the user's last message. Czech: invoke `controlled-czech:controlled-czech` once per session. Other: concise English, invoke `simple-english` once per session. File prose: `rules/lang-markdown.md`.

## Playbooks

The playbooks and the agents are in the `playbooks` plugin: invoke `playbooks:<name>`, for example `playbooks:grill`.

- `grill`: start of a task that changes files. Steering selection + 5-point check.
- `spec`: new feature, migration, change across projects, or the user asks for spec. Halts after requirements, design, tasks.
- `vibe`: default for every other task that changes files.
- `tdd-task`: run one spec sub-task red -> green -> refactor.
- `steering-write`: create/update `.steering/` or `.specs/` files.
- `investigate`: locate code, map an area.
- `research`: collect facts and options for a later decision, no code. Not for a quick question.
- `review`: review a PR, branch, or diff. In an agent if this session wrote the code.
- `review-security`: security review of a PR, branch, or diff. Same agent rule.
- `setup-project`: create or migrate `CLAUDE.md` and the project folders, register the project code.
- `tasks`: the user's task list across all projects.
- `ponytail:ponytail`: before the first code edit, if it is not active.
