---
name: review
description: Use to review a pull request, branch, diff, or file for correctness and regression risk. Use when the user asks for a review or a code review, after a spec feature, or before a commit of non-trivial work. For a security review, use `review-security`.
---

# Review

Target: `$ARGUMENTS`. Resolve it with `references/common.md` (section Target).

## Where to Run

- If this session wrote or changed the code under review, run the review in the `reviewer` agent, because your own context would bias the review. Give the agent only the target refs and the PR link, not your view of the change.
- Otherwise, for example a pull request of another developer in a new chat, do the review here. The context is already clean, and an agent only adds cost.
- If the user also asked for a security review, follow section Both Reviews in `references/common.md`.
- In Antigravity the agent cannot run commands. Give it the `git diff` output and the paths of the new files.

## Steps

1. Get the diff and read each changed file at the head ref.
2. Read the connected code, not only the diff: callers, tests, config of every changed symbol.
3. For each changed flow, read the full path from the entry point to the external call or the store. Read also the unchanged lines on this path (deserialization, mapping, authorization). The change can depend on a defect in code that it does not touch.
4. If `.specs/<feature>/` exists for the change, read `requirements.md` and `design.md`.
5. If `REVIEW.md` exists in the repository root, read it. It defines what a blocker is for this repository and what to skip.
6. Check each item:
   - Logic: off-by-one, null, empty input, wrong condition, wrong order, missing `await`.
   - Contract: every caller of a changed signature updated. Public API change flagged.
   - Requirements: each requirement id has code and a test. No behavior beyond the spec.
   - Errors: no swallowed exception, no data loss path, no secret in logs.
   - Security basics: input validation at trust boundaries, SQL parameters, authz checks unchanged. For a full security review, use `review-security`.
   - Data: migrations reversible or flagged, no destructive change without a note.
   - Data access: each table and column in a new or changed query exists. Evidence: a schema read or a query run on a test or development database. A name without evidence is a `warn`.
   - Parity: a claim "works the same as <old system>" has evidence for each step of the flow, not only for the changed steps.
   - Tests: new logic has a test. Tests assert behavior, not implementation.
   - Rules: `rules/lang-*.md` and steering constraints obeyed.
   - Size: no speculative code, no unused abstraction, no unrelated change.
7. Report only findings with evidence.
8. Report at most 5 nits, because nits without a limit cause endless fix rounds. Skip lockfiles, generated code, and what CI or the build already checks.
9. If the same defect occurs in more places, report it once and list each place.
10. Do not edit files. The user or the calling playbook decides what to fix.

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
