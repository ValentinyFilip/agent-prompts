---
name: verify
description: Use after a change to run this application like a user and see the changed behavior work. Gives the exact commands to start the app from a fresh clone, seed data, and try the changed flow.
---

# Verify <Project Name>

Unit tests can pass while the feature is broken. This skill runs the real flow.

## Start

1. Restore and build: `<dotnet build ...>`
2. Start the dependencies: `<docker compose up -d db>` (or: not needed)
3. Seed test data: `<command>` (or: not needed)
4. Start the app: `<dotnet run --project ...>`. It listens on `<http://localhost:5000>`.

## Try the Change

1. Exercise the changed flow the way a user does: `<curl / browser URL / CLI call>`.
2. Try one invalid input and check the error response.
3. Show the output, the response, or a screenshot as evidence.

## Stop

1. Stop the app and the dependencies: `<command>`.

## Notes

- Test credentials and URLs: `<appsettings.Development.json or seed file>`. Never use production values.
- Known slow or flaky parts: `<none>`.
