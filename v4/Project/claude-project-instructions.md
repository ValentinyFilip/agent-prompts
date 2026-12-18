# Claude Project Instructions (Template)

Paste this text into the instructions of a Claude Code Project. Project threads read `CLAUDE.md` and these instructions. They do not load the repository deny rules or hooks, so CI and branch protection are the hard checks.

## Scope

This project covers `<repository>` and `<area or feature>`. Do not change other repositories.

## Done

A task is done when:

1. `scripts/check.ps1` passes.
2. The `verify` skill was followed for the changed flow, and its evidence is in the report.
3. The branch is pushed and a pull request (merge request) is open. Do not merge it.

## Off Limits

- `.env*`, `appsettings.Production.json`, secrets.
- `.claude/settings.json`, `scripts/check.ps1`, CI configuration.
- `tests/acceptance/**` after the user approved the tests.

## Stop and Ask

- A requirement is unclear, or two requirements conflict.
- The same check fails three times.
- The change needs a new package, a database migration, or a change outside the scope.

## Approval Before Acting

- Deploys, production database queries, messages to people.

## Threads

- Propose the threads first. Run at most three at the same time.
- Two threads never change the same files.
