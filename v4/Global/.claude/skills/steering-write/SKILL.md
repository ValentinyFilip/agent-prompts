---
name: steering-write
description: Use to create, update, audit, or compress any file in .steering/ or .specs/. Enforces the six-field frontmatter, the canonical path mapping, the halt for approval, and the optional dual-file (*.original.md + Caveman *.md) mode.
---

# Steering Write

## Modes

- Single-file (default): one normal `<base>.md` per document, pragmatic ASD-STE100 prose.
- Dual-file (optional): only if `.steering/.dual-file` exists in the repo. Pair `<base>.original.md` (ASD-STE100, for humans) + `<base>.md` (Caveman, for the agent). Read `references/compression.md` before compressing.

## Frontmatter (both modes, every file)

Exactly these six fields, this order, one blank line after the closing `---`:

```yaml
---
id: "<kebab-case-id>"
title: "<human-readable-title>"
description: "<short-1-2-sentence-summary>"
applies_to: "<glob-pattern-or-path>"
tags: ["<tag1>", "<tag2>"]
last_updated: "YYYY-MM-DD"
---
```

- `id`: unique lowercase kebab-case across `.steering/**` and `.specs/**`.
- `title`, `description`, `applies_to`: quoted strings.
- `tags`: inline array, at least one lowercase kebab-case tag, no duplicates.
- `last_updated`: today's real local date.
- Dual-file: both files carry byte-identical frontmatter.

## Steps: Create or Update

1. Resolve the path:
   - `.steering/`: use `references/path-mapping.md`. State the resolved absolute path(s).
   - `.specs/<feature>/`: `requirements.md`, `design.md`, `tasks.md` (templates in the `spec` skill).
2. Reject a path outside `.steering/` or `.specs/`, including `..` traversal.
3. Update: read the existing file(s) first. Edit only the affected sections.
4. Create: after the write, the validator `--all` run reports `id` collisions. Before the write, pick an `id` that is not in the steering index. Use `references/templates.md` for `.steering/` document types.
5. Never invent a project fact. Ask the user for missing content.
6. Show the proposed content or diff to the user. Halt. Wait for explicit approval.
7. After approval, ask the user to create the empty marker file `.agent-local/approve-steering`:
   - CLI: `! touch .agent-local/approve-steering`.
   - Desktop app: in their own terminal or File Explorer. `!` does not run a command there.
   - Give the marker path from the hook message. It is in the session root, also when you write in a git worktree.
   Never create the marker yourself. One marker approves one document for 30 minutes: `<base>.md`, `<base>.original.md`, and your fixes after validator errors. The `pre-tool-guard` hook deletes the marker at the first write and keeps the approval in `.agent-local/approve-steering.granted`. A different document needs a new marker.
8. Write the file. Dual-file: write `<base>.original.md`, then at once generate `<base>.md` per `references/compression.md`. One approval covers both files.
9. The `validate-steering` hook runs the validator after each write. Fix every error it reports.

## Exception: Checkbox Tick

Ticking `- [ ]` to `- [x]` in `tasks.md` / `tasks.original.md` after a verified sub-task needs no approval and no marker. The guard allows an `Edit` whose only change is `[ ]` -> `[x]`.

## Audit (report only)

1. Run `python <this skill folder>/scripts/validate_frontmatter.py --all <repo-root>`.
2. Report PASS/FAIL per file or pair as a table. Do not fix anything during an audit.
3. Flag noncanonical paths from `references/path-mapping.md`.

## Definition of Done

- [ ] Path canonical and inside `.steering/` or `.specs/`.
- [ ] User approved the content before each write.
- [ ] Validator reports OK for each written file (and pair parity in dual-file mode).
- [ ] Dual-file: original unchanged by compression, every fact and MUST/SHALL/SHOULD/MAY preserved.
- [ ] No unrelated steering file touched.
