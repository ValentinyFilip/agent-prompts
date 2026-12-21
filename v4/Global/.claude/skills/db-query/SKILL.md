---
name: db-query
description: Use before any SQL query against a database (Rider database tools, an MCP SQL tool, sqlcmd, psql) - to look up data, verify a fix, or read a schema. Runs read-only queries on test and development databases. Runs a production query only after the same query passed on test and the user approved production.
---

# Database Query

## Steps

1. Identify the database: the connection, the database name, and the environment. Treat it as production if:
   - `.agent-local/db-environments.json` lists it (`{"production": ["<database name or connectionId regex>"]}`, whole-name match, case ignored),
   - the name or the connection contains `prod` or `live`,
   - the steering or the user says that it is production,
   - you are not sure.
2. Write the query read-only:
   - `SELECT` only. No `INSERT`, `UPDATE`, `DELETE`, `MERGE`, DDL, or a procedure that writes.
   - Name the columns. Select only the columns that the task needs.
   - Limit the rows (`TOP 100`, `LIMIT 100`), unless the query counts or aggregates.
3. Test or development database: run the query. Show the row count and at most 20 rows.
4. Production:
   1. Run the same query on the test database first. If it fails or returns wrong data, fix it on test.
   2. Tell the user in one line that the query passed on test.
   3. If the user did not approve production queries in this session, show the query in a `sql` block with the database name and what the result decides. Wait for the approval or for the pasted result.
   4. If the user approved, run the query on production. The approval applies to read-only queries of the current task.
   5. Each new or changed query goes through test first again.
5. A data change in any environment: do not run it. Write a script that starts with `BEGIN TRAN` and ends with `ROLLBACK`, show it, and ask.
6. Personal data (names, contacts, addresses): do not copy it into files, commits, `.agent-local/`, or replies. To compare personal values, return only `ANO`/`ne` flags, lengths, or `CHECKSUM`.

## Hard Rules

- The `db-guard` hook blocks an MCP SQL query on production if the same query did not run on a non-production connection in this session. If a production database is not in `.agent-local/db-environments.json` and its name has no `prod` or `live`, ask the user to add it.
- Never run a query on production without the user's approval in this session.
- Never run a query on production that did not pass on test first.
- Never run a data change.
- If the test database has no data for the case, say so. Run the query on test anyway to check the syntax and the result columns. Then go to production only with approval.
- Data on the test environment that a test created (for example a record created through an API) can stay. Do not delete it or cancel it, and do not ask the user to do it.

## Definition of Done

- [ ] Environment identified, production treated as production.
- [ ] Only read-only queries ran.
- [ ] Each production query passed on test first.
- [ ] Production queries ran only with the user's approval, or were given to the user to run.
