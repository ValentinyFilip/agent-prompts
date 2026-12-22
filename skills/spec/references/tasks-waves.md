---
id: "<feature>-tasks"
title: "<Feature> Tasks"
description: "<One sentence: the waves that deliver the feature.>"
applies_to: "<glob of the affected code>"
tags: ["tasks", "<feature>"]
last_updated: "YYYY-MM-DD"
---

# <Feature> Tasks

Rules: one sub-task at a time. Tick `[x]` right after its verification passes. At the end of each wave, commit per `spec` Phase 4.

## Wave 0: Acceptance Tests

- [ ] 0.1 Acceptance tests in `tests/acceptance/`: the observable behavior of each requirement, from the user's view. Few tests, end-to-end where possible. Verify: the tests compile and fail for the expected reason.
- [ ] 0.2 User reviews and commits the tests. Then the user adds `Edit(/tests/acceptance/**)` to `deny` in `.claude/settings.local.json`, and removes it after the merge.

## Wave 1: Database

- [ ] 1.1 <Change>. Covers: P1. Files: `<path>`. Verify: `<command>`.
- [ ] 1.2 <Change>. Depends on: 1.1. Verify: `<command>`.

## Wave 2: Backend

- [ ] 2.1 <Change>. Covers: P2. Files: `<path>`. Verify: `<command>`.
- [ ] 2.2 <Query change>. Covers: P3. Files: `<path>`. Verify: `<command>` + read-only run with `db-query` on the test database, results compared with the old implementation.

## Wave 3: Integration and API

- [ ] 3.1 <Change>. Verify: `<command>`.

## Wave 4: Review

- [ ] 4.1 Run the reviews per `spec` Phase 4 step 3. Fix or record each blocker.
