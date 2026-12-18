# Local Semantic Code Tools

This repository has two MCP servers for C# code:

- JetBrains Rider MCP: symbol search, symbol info, find implementations, find usages, diagnostics.
- JetBrains Context MCP: natural-language search over the codebase.

The exposed names are `mcp__<server>__<tool>` and depend on the local MCP configuration. Map them from the tool list. If the servers are unclear, ask the user to run `/mcp`.

## Why Use Them First

For C# symbols, these tools give exact results. Grep finds text, so it misses implementations behind an interface and finds names in comments and strings. Find usages also lists every file that a change touches.

The `investigate` skill gives the order: Context search for an unknown name, Rider for a known symbol, find implementations and find usages before a change.

## When Grep Is Correct

- Rider needs a running IDE. If a call fails or the server is offline, use `Grep`, `Glob`, and targeted `Read`, and say so in one line. Do not retry an offline server.
- The tools return zero results.
- The file is not C#: `.json`, `.yml`, `.md`, `.ps1`, and more.

## Diagnostics

If Rider diagnostics are available, check them before `dotnet build`. They are faster and show the same type errors. The Stop hook still builds before the task ends.

## sharp-codemode

If the sharp-codemode server is present, the same tools are available as `Codemode.Rider.*` and `Codemode.Context.*` in a script. Use `search` to find the function signatures. The same order applies.
