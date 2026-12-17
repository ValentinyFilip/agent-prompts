---
id: "<feature>-tasks"
title: "<Feature> Tasks"
description: "<One sentence: the waves that deliver the feature.>"
applies_to: "<glob of the affected code>"
tags: ["tasks", "<feature>"]
last_updated: "YYYY-MM-DD"
---

# <Feature> Tasks

Rules: one sub-task at a time. Tick `[x]` right after its verification passes. Commit proposal at the end of each wave.

## Wave 1: Database

- [ ] 1.1 <Change>. Covers: P1. Files: `<path>`. Verify: `<command>`.
- [ ] 1.2 <Change>. Depends on: 1.1. Verify: `<command>`.

## Wave 2: Backend

- [ ] 2.1 <Change>. Covers: P2. Files: `<path>`. Verify: `<command>`.
- [ ] 2.2 <Query change>. Covers: P3. Files: `<path>`. Verify: `<command>` + read-only run with `db-query` on the test database, results compared with the old implementation.

## Wave 3: Integration and API

- [ ] 3.1 <Change>. Verify: `<command>`.

## Wave 4: Review

- [ ] 4.1 Run the `review` skill on the feature diff. Fix or record each blocker.
