---
name: review
description: Use to review a diff, branch, or file for correctness and regression risk, in a fresh context that did not write the change. Use after a spec feature, before a commit of non-trivial work, or when the user asks for a review.
context: fork
agent: reviewer
---

# Review

If this skill does not already run in a subagent (Antigravity ignores `context: fork`), run it in the `reviewer` subagent. Give the subagent the target and the `git diff` output: it cannot run commands there.

Target: `$ARGUMENTS`. If empty, review the uncommitted diff (`git diff HEAD`).

## Steps

1. Get the diff: `git diff <base>...HEAD`, `git diff HEAD`, or the named file.
2. Read the connected code, not only the diff: callers, tests, config of every changed symbol.
3. If `.specs/<feature>/` exists for the change, read `requirements.md` and `design.md`.
4. Check each item:
   - Logic: off-by-one, null, empty input, wrong condition, wrong order, missing `await`.
   - Contract: every caller of a changed signature updated. Public API change flagged.
   - Requirements: each requirement id has code and a test. No behavior beyond the spec.
   - Errors: no swallowed exception, no data loss path, no secret in logs.
   - Security: input validation at trust boundaries, SQL parameters, authz checks unchanged.
   - Data: migrations reversible or flagged, no destructive change without a note.
   - Tests: new logic has a test. Tests assert behavior, not implementation.
   - Rules: `rules/lang-*.md` and steering constraints obeyed.
   - Size: no speculative code, no unused abstraction, no unrelated change.
5. Report only findings with evidence. Do not edit files.

## Output

```text
path:line: blocker|warn|nit: problem. fix.
```

Or `No findings.` Order: blockers first.

## Definition of Done

- [ ] Every finding has `path:line`, severity, problem, fix.
- [ ] Connected code read for each changed symbol.
- [ ] No file edited.
