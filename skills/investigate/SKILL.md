---
name: investigate
description: Use to find a C# symbol, its callers or implementations, or what breaks if it changes, and to map a codebase area before a change. A lookup of a known file or a plain text search does not need it. For a C# symbol, use the Rider MCP tools (search_symbol, find_usages, find_implementations, get_symbol_info) before Grep or a grep command. If the search needs more than ~15 files to read, delegate it to the explorer agent.
---

# Investigate

## Steps

1. If `.agent-local/local-tools.md` exists, read it. It lists the semantic tools and when a fallback is allowed.
2. Map each needed capability to an exposed MCP tool name (`mcp__<server>__<tool>`). If the tool is deferred, load it with `ToolSearch` first. If unclear, ask the user to run `/mcp`.
3. For C# code, use this order. A grep for a C# class, interface, method, or property name is the wrong first tool:
   1. Name unknown: semantic search (JetBrains Context) with a focused natural-language query.
   2. Name known: `mcp__rider__search_symbol` (where is it) or `mcp__rider__get_symbol_info` (signature, docs).
   3. Callers: `mcp__rider__find_usages`. Implementations of an interface or overrides: `mcp__rider__find_implementations`.
   4. Before a change: find usages and find implementations for each symbol you will touch.
4. Use `Grep`, `Glob`, a grep command, or targeted `Read` only if:
   - the semantic tools are absent, return an error, or return zero results, or
   - the file is not C# (`.json`, `.yml`, `.md`, `.ps1`, and more), or
   - you search text that is not a symbol (a log message, a string literal, a configuration key).
   Say the reason in one line. The `search-hint` hook reminds you when you grep a C# symbol.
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
