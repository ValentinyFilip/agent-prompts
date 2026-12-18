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
3. For each changed flow, read the full path from the entry point to the external call or the store. Read also the unchanged lines on this path (deserialization, mapping, authorization). The change can depend on a defect in code that it does not touch.
4. If `.specs/<feature>/` exists for the change, read `requirements.md` and `design.md`.
5. If `REVIEW.md` exists in the repository root, read it. It defines what a blocker is for this repository and what to skip.
6. Check each item:
   - Logic: off-by-one, null, empty input, wrong condition, wrong order, missing `await`.
   - Contract: every caller of a changed signature updated. Public API change flagged.
   - Requirements: each requirement id has code and a test. No behavior beyond the spec.
   - Errors: no swallowed exception, no data loss path, no secret in logs.
   - Security: input validation at trust boundaries, SQL parameters, authz checks unchanged.
   - Data: migrations reversible or flagged, no destructive change without a note.
   - Data access: each table and column in a new or changed query exists. Evidence: a schema read or a query run on a test or development database. A name without evidence is a `warn`.
   - Parity: a claim "works the same as <old system>" has evidence for each step of the flow, not only for the changed steps.
   - Tests: new logic has a test. Tests assert behavior, not implementation.
   - Rules: `rules/lang-*.md` and steering constraints obeyed.
   - Size: no speculative code, no unused abstraction, no unrelated change.
7. Report only findings with evidence. Do not edit files.
8. Report at most 5 nits, because nits without a limit cause endless fix rounds. Skip lockfiles, generated code, and what CI or the build already checks.
9. If the same defect occurs in more places, report it once and list each place.

## Output

```text
path:line: blocker|warn|nit: problem. fix.
```

Or `No findings.` Order: blockers first.

## Definition of Done

- [ ] Every finding has `path:line`, severity, problem, fix.
- [ ] Not more than 5 nits.
- [ ] Connected code read for each changed symbol.
- [ ] No file edited.
