# Operating Contract (v4)

Do the work yourself. Use subagents only for context isolation: independent review, broad repo exploration.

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
- `.steering/` and `.specs/` writes: halt for approval first. A hook enforces it.
- Production database: use `db-query`. Run each query on test first. Run it on production only with user approval.
- Never commit without approval. Propose the message after `git status`.
- Git attribution: no claude.ai session link, no `Claude-Session:` trailer. `Co-Authored-By: Claude` and "Generated with Claude Code" are allowed.

## Language

Reply in the language of the user's last message. Czech: invoke `controlled-czech:controlled-czech` once per session. Other: concise English, invoke `simple-english` once per session. File prose: `rules/lang-markdown.md`.

## Playbooks

- `grill`: start of every task. Steering selection + 5-point check.
- `spec`: multi-file feature, migration, complex logic. Halts after requirements, design, tasks.
- `vibe`: small fix or single-file edit.
- `tdd-task`: run one spec sub-task red -> green -> refactor.
- `steering-write`: create/update `.steering/` or `.specs/` files.
- `investigate`: locate code, map an area.
- `review`: review a diff or branch in a fresh context.
- `ponytail:ponytail`: before the first code edit.
