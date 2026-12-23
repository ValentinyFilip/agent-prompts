---
name: spec
description: Use only for a new feature, a database migration, a change across more than one project, or when the user asks for spec. Not for fixes or refactors inside one project (use vibe). Runs requirements -> design -> tasks in .specs/<feature>/ with a halt for user approval after each phase, then hands off to tdd-task.
---

# Spec Mode

Prerequisite: `grill` is done and selected `spec`. Write all files with the `steering-write` skill (frontmatter, approval marker, dual-file mode).

## Phase 0: Reminder

If this reminder is not in this session yet, show this one line: `💡 Spec: /model opus, /effort medium. Use high only for a hard design.`

## Phase 1: Requirements

1. Use the five grill points as input.
2. If the scope is large, delegate broad code mapping to the `explorer` subagent. Keep the decisions yourself.
3. Collect the facts from code and steering. If `.agent-local/` has a `*-research.md` file on the topic, read it first: `[user]` lines are decided, `[prop]` and `[open]` lines are not. If the feature reads or writes a database, also read the schema and sample data with `db-query` on a test or development database. Write each fact that you could not check as an assumption.
4. Write `.specs/<feature>/requirements.md` from `references/requirements-ears.md`.
5. Halt. Tell the user to inspect the file. Wait for explicit approval. Silence is not approval.

## Phase 2: Design

1. Write `.specs/<feature>/design.md` from `references/design.md`.
2. Each correctness property must trace to a requirement id.
3. Each new or changed database query names only tables and columns that you found in the schema.
4. Halt. Wait for explicit approval.

## Phase 3: Tasks

1. Write `.specs/<feature>/tasks.md` from `references/tasks-waves.md`.
2. Start with Wave 0: acceptance tests that prove the requirements from the user's view. The user locks them with a deny rule, so the implementation cannot change a test to make it pass. Then order waves by dependency: database -> backend -> integration/API -> UI.
3. Give each sub-task one verification command. A sub-task that adds or changes a database query also runs it read-only on a test or development database. If an old implementation exists, the sub-task compares the results with it.
4. Halt. Wait for explicit approval.
5. After approval, show: `💡 Waves: stay on this model. For a cheaper run, start a new session with /model sonnet and run tdd-task on .specs/<feature>/tasks.md.` A model switch in this session loses the earlier reasoning.
6. The approval of `tasks.md` starts continuous mode (Phase 4), unless the user asks to halt after each wave.

## Phase 4: Execution

1. Run `tdd-task` for each sub-task, one at a time, in wave order.
2. At the end of each wave:
   - Continuous mode (default after `tasks.md` approval, or when the user says "do not ask after a wave"): run `git status`, commit the wave as `feat(<feature>): wave <n> - <summary>`, and start the next wave. Do not ask.
   - Halt mode (the user asked to halt after each wave): run `git status`, propose a commit message, wait for approval.
   - Wave 0: the user reviews and commits the acceptance tests. Halt for it in both modes.
   - In both modes, halt only per the Halt Rules.
3. After the last wave: run the `review` skill on the feature diff. If the feature touches authentication, user input, SQL, files, secrets, or a public endpoint, run also `review-security`. This session wrote the code, so both reviews run in agents, in parallel. Show the findings. Fix the blockers. One review round is enough.
4. If the project has a `verify` skill, follow it for the changed flows.
5. In the final summary, give the evidence for each requirement: a test, a query result, or a run. Mark each requirement without evidence as not verified. A change in a flow is verified only if the full flow ran, not only the changed lines.

## Halt Rules

- Never start the next phase without explicit approval of the current file.
- In Phase 4, halt only if: Wave 0 is complete, a verification fails three times on the same error (Rule of 3), a requirement or the design is unclear or contradicts the code, a step needs an approval marker or a production query, or the user asked to halt.
- If the user asks for changes, edit the file and halt again.
- If a halt is open, state it in the last line of the reply.

## Definition of Done

- [ ] `requirements.md`, `design.md`, `tasks.md` exist, pass the validator, and each one was approved.
- [ ] Model/effort reminder shown at the start and after the approval of `tasks.md`.
- [ ] Every sub-task is ticked `[x]` with its verification passed.
- [ ] Review findings shown to the user.
- [ ] Each requirement has evidence, or the summary marks it as not verified.
- [ ] Each wave committed (continuous mode) or its commit message proposed (halt mode).
