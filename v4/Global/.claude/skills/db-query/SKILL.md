---
name: db-query
description: Use before any SQL query against a database (Rider database tools, an MCP SQL tool, sqlcmd, psql) - to look up data, verify a fix, or read a schema. Runs read-only queries on test and development databases. For production, it prepares the query for the user to run.
---

# Database Query

## Steps

1. Identify the database: the connection, the database name, and the environment. Treat it as production if:
   - the name or the connection contains `prod` or `live`,
   - the steering or the user says that it is production,
   - you are not sure.
2. Write the query read-only:
   - `SELECT` only. No `INSERT`, `UPDATE`, `DELETE`, `MERGE`, DDL, or a procedure that writes.
   - Name the columns. Select only the columns that the task needs.
   - Limit the rows (`TOP 100`, `LIMIT 100`), unless the query counts or aggregates.
3. Test or development database: run the query. Show the row count and at most 20 rows.
4. Production: do not run the query. Show it in a `sql` block with the database name and what the result decides. Wait for the user to paste the result.
5. A data change in any environment: do not run it. Write a script that starts with `BEGIN TRAN` and ends with `ROLLBACK`, show it, and ask.
6. Personal data (names, contacts, addresses): do not copy it into files, commits, `.agent-local/`, or replies.

## Hard Rules

- Never run a query on production yourself, also not a read-only one.
- Never run a data change.
- If the test database has no data for the case, say so. Do not move to production instead.

## Definition of Done

- [ ] Environment identified, production treated as production.
- [ ] Only read-only queries ran, only on test or development.
- [ ] Production queries given to the user to run.
