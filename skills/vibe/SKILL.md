---
name: vibe
description: Default playbook for a task that changes files - a bug fix, a refactor, a config or docs edit, also across several files of one project. Use spec instead only for a new feature, a migration, or a change across projects. Skips .specs/ planning documents but keeps the compact grill, verification by build or test, and the git checkpoint.
---

# Vibe Mode

## Steps

1. If `grill` did not run for this task, invoke it first. Use its result as the input.
2. Invoke `ponytail:ponytail` before the first code edit if it is not active. Apply its ladder to each change.
3. If you do not know where the code is, or a C# symbol will change, use the `investigate` skill. Do not open files recursively.
4. For a bug in backend logic: write a test that reproduces it first (red), then fix (green).
5. Make the change. Touch only lines that trace to the request. Match the existing style.
6. Verify:
   - Backend/core logic: run the tests that cover the change.
   - Config, UI, docs: run the build or lint.
   - App behavior: follow the project `verify` skill if it exists.
   - The Stop hook runs `scripts/check.ps1` (or builds the changed C# projects) when you finish. Fix what it reports.
7. If verification fails three times on the same error, stop and ask the user (Rule of 3).
8. Update `.agent-local/activeContext.md` and `.agent-local/sessionProgress.md` in Caveman shorthand. In `activeContext.md`, keep one entry for each open task: rewrite the entry of this task, do not append a log. Write only what the next session needs (state, decisions, open items). Git has the change history.
9. Run `git status`. Propose a commit message. Do not commit without approval.

## Definition of Done

- [ ] `grill` ran for this task. Its assumptions are shown.
- [ ] Change is the smallest that fully solves the request. No speculative code.
- [ ] Tests or build/lint ran and passed. Output quoted if anything failed.
- [ ] `.agent-local/` files updated.
- [ ] `git status` shown and a commit message proposed.
