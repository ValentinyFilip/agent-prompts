---
name: vibe
description: Use for a minor bug fix, styling tweak, config edit, or single-file change. Skips .specs/ planning documents but keeps the compact grill, verification by build or test, and the git checkpoint.
---

# Vibe Mode

## Steps

1. Run `grill` in compact form: if the five points are clear, state them in one short block and continue. Otherwise ask one round.
2. Invoke `ponytail:ponytail` before the first code edit. Apply its ladder to each change:
   1. Skip a change with no current need.
   2. Reuse code that exists in the repository.
   3. Use the standard library.
   4. Use a native platform feature.
   5. Use a dependency that is already installed.
   6. Write the minimum code that works.
   Never cut input validation, error handling that prevents data loss, security, or requested behavior.
3. Locate the code with the `investigate` skill. Do not open files recursively.
4. For a bug in backend logic: write a test that reproduces it first (red), then fix (green).
5. Make the change. Touch only lines that trace to the request. Match the existing style.
6. Verify:
   - Backend/core logic: run the tests that cover the change.
   - Config, UI, docs: run the build or lint.
   - The `post-edit-build` hook reports C# build errors. Fix them before you continue.
7. If verification fails three times on the same error, stop and ask the user (Rule of 3).
8. Update `.agent-local/activeContext.md` and `.agent-local/sessionProgress.md` in Caveman shorthand: focus, changed files, open items.
9. Run `git status`. Propose a commit message. Do not commit without approval.

## Definition of Done

- [ ] Five points stated or answered.
- [ ] Change is the smallest that fully solves the request. No speculative code.
- [ ] Tests or build/lint ran and passed. Output quoted if anything failed.
- [ ] `.agent-local/` files updated.
- [ ] `git status` shown and a commit message proposed.
