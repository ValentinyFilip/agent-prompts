---
name: investigate
description: Use to locate code, answer "where is X", or map a codebase area before a change. Semantic tools first (per .agent-local/local-tools.md), then grep. If the search needs more than ~15 files to read, delegate it to the explorer agent.
---

# Investigate

## Steps

1. If `.agent-local/local-tools.md` exists, read it. It lists the semantic tools and when a fallback is allowed.
2. Map each needed capability to an exposed MCP tool name (`mcp__<server>__<tool>`). If unclear, ask the user to run `/mcp`.
3. For C# code, use this order:
   1. Name unknown: semantic search (JetBrains Context) with a focused natural-language query.
   2. Name known: Rider symbol search or symbol info.
   3. Before a change: Rider find-implementations and find-usages for the symbols you will touch.
4. Use `Grep`, `Glob`, or targeted `Read` only if:
   - the semantic tools are absent, return an error, or return zero results, or
   - the file is not C# (`.json`, `.yml`, `.md`, `.ps1`, and more).
5. If the question is about a database (table, column, join, data shape), code and steering are not proof. Read the schema or sample rows with the `db-query` skill on a test or development database. Never guess a table or column name.
6. Read only the parts of a file you need. Do not dump whole files into context.
7. If the search needs more than ~15 files to read, delegate to the `explorer` agent and ask for a summary in the `file:line — symbol — note` format. Otherwise search directly. Give the agent one question and the known scope.
8. Stop when the question is answered. No fixes, no design, no opinions.

## Output

```text
<question>
- path/to/File.cs:42 — SymbolName — one-line note
- path/to/Other.cs:10 — OtherSymbol — one-line note
not found: <what was searched and with which tool>
fallback: <none | reason grep was used>
```

## Definition of Done

- [ ] Every claim has a `path:line`.
- [ ] Semantic tools tried first for C#, or the fallback reason stated.
- [ ] Usages of every symbol that will change are listed.
