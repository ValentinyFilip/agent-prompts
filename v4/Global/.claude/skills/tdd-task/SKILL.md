---
name: tdd-task
description: Use to execute exactly one sub-task from .specs/<feature>/tasks.md with a red -> green -> refactor loop, then tick its checkbox before starting the next sub-task (Rule of One).
---

# TDD Sub-Task

Input: one sub-task id from `.specs/<feature>/tasks.md`. Read its correctness properties in `design.md`.

## Steps

1. Pick the first unticked sub-task whose dependencies are ticked. Work on this one only.
2. Invoke `ponytail:ponytail` if it is not active. Apply its ladder to the change.
3. Red:
   1. Write or change the test that proves the listed correctness property.
   2. Use the test framework from the steering tech file or the existing tests.
   3. Run the test. Make sure that it fails for the expected reason. A compile error is not a valid red.
4. Green:
   1. Write the minimum application code that makes the test pass.
   2. Run the test again. It must pass.
5. Refactor:
   1. Clean up only the code of this sub-task. Obey `rules/lang-*.md` and steering.
   2. Run the sub-task verification command and the neighboring tests. No regressions.
   3. If the sub-task adds or changes a database query that the tests do not run against a real database, run it read-only with `db-query` on a test or development database. If an old implementation exists, compare the results with it.
6. If one error survives three fix attempts, stop and ask the user (Rule of 3).
7. Tick the sub-task `[x]` in `tasks.md` right after verification passes. In dual-file mode, tick the same line in `tasks.original.md`. This tick needs no approval marker: see `steering-write`.
8. Update `.agent-local/sessionProgress.md` in Caveman shorthand.
9. Only now start the next sub-task. Never batch sub-tasks.
10. If this sub-task closes a wave, follow `spec` Phase 4 step 2: in continuous mode commit the wave and start the next sub-task without a question, in halt mode propose a commit message and wait.

## Definition of Done

- [ ] The test failed before the change and passes after it.
- [ ] Verification command of the sub-task passed. Output available.
- [ ] Each new or changed database query ran on a test or development database, or the reply says why not.
- [ ] No unrelated file changed.
- [ ] Checkbox ticked in `tasks.md` (and `tasks.original.md` in dual-file mode).
- [ ] `.agent-local/sessionProgress.md` updated.
