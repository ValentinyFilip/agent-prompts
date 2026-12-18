---
name: spec
description: Use for a multi-file feature, a database migration, an architecture addition, or complex logic. Runs requirements -> design -> tasks in .specs/<feature>/ with a halt for user approval after each phase, then hands off to tdd-task.
---

# Spec Mode

Prerequisite: `grill` is done and selected `spec`. Write all files with the `steering-write` skill (frontmatter, approval marker, dual-file mode).

## Phase 0: Reminder

Show: `💡 Before Phase 1, switch to the strongest model with high reasoning (Claude Code: /model opus, /effort high or xhigh).`

## Phase 1: Requirements

1. Use the five grill points as input.
2. If the scope is large, delegate broad code mapping to the `explorer` subagent. Keep the decisions yourself.
3. Collect the facts from code and steering. If the feature reads or writes a database, also read the schema and sample data with `db-query` on a test or development database. Write each fact that you could not check as an assumption.
4. Write `.specs/<feature>/requirements.md` from `references/requirements-ears.md`.
5. Halt. Tell the user to inspect the file. Wait for explicit approval. Silence is not approval.

## Phase 2: Design

1. Write `.specs/<feature>/design.md` from `references/design.md`.
2. Each correctness property must trace to a requirement id.
3. Each new or changed database query names only tables and columns that you found in the schema.
4. Halt. Wait for explicit approval.
5. After approval, show: `💡 Spec design approved. Before Wave-based Task Planning, switch to a standard model with medium reasoning (Claude Code: /model sonnet, /effort medium).`

## Phase 3: Tasks

1. Write `.specs/<feature>/tasks.md` from `references/tasks-waves.md`.
2. Start with Wave 0: acceptance tests that prove the requirements from the user's view. The user locks them with a deny rule, so the implementation cannot change a test to make it pass. Then order waves by dependency: database -> backend -> integration/API -> UI.
3. Give each sub-task one verification command. A sub-task that adds or changes a database query also runs it read-only on a test or development database. If an old implementation exists, the sub-task compares the results with it.
4. Halt. Wait for explicit approval.
5. After approval, show: `💡 Task planning approved. Before the first TDD Wave, switch to a standard or fast model (Claude Code: /model sonnet, /effort medium or low).`

## Phase 4: Execution

1. Run `tdd-task` for each sub-task, one at a time, in wave order.
2. At the end of each wave: run `git status`, propose a commit message, wait for approval.
3. After the last wave: run the `review` skill on the feature diff. If the feature touches authentication, user input, SQL, files, secrets, or a public endpoint, run also `review-security`. This session wrote the code, so both reviews run in agents, in parallel. Show the findings. Fix the blockers. One review round is enough.
4. If the project has a `verify` skill, follow it for the changed flows.
5. In the final summary, give the evidence for each requirement: a test, a query result, or a run. Mark each requirement without evidence as not verified. A change in a flow is verified only if the full flow ran, not only the changed lines.

## Halt Rules

- Never start the next phase without explicit approval of the current file.
- If the user asks for changes, edit the file and halt again.
- If a halt is open, state it in the last line of the reply.

## Definition of Done

- [ ] `requirements.md`, `design.md`, `tasks.md` exist, pass the validator, and each one was approved.
- [ ] Model/effort reminder shown at each matching halt.
- [ ] Every sub-task is ticked `[x]` with its verification passed.
- [ ] Review findings shown to the user.
- [ ] Each requirement has evidence, or the summary marks it as not verified.
- [ ] `git status` shown and a commit message proposed for each wave.
