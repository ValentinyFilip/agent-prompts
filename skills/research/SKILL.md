---
name: research
description: Use to collect facts and options for a later decision, with no code - compare libraries, services, or approaches, or find out what a planned feature needs. Use when the user says research, "udělej research", "zjisti možnosti", or "co by to obnášelo". Writes notes to .agent-local/<topic>-research.md. Not for a quick question (answer it directly), not to locate code (use investigate), not for a feature that the user wants to build now (use grill).
---

# Research

The main session does the research, because the user answers questions during it. It writes only to `.agent-local/`, so it needs no `grill`.

## Steps

1. Write in one sentence which decision the research must support. Then list what the user already decided. If the decision is not clear, ask before you search.
2. If `.agent-local/` already has a `*-research.md` file on the topic, continue in it. Do not create a second file.
3. Collect the project facts first: code with `investigate`, database facts with `db-query`.
4. Collect the external facts from the primary source: official documentation, source code, release notes, a security advisory. A search result is not a source, so open the page.
5. For a version, price, limit, license, or known vulnerability, always read the current source. Never write it from memory.
6. Delegate only the reading: more than ~15 files to the `explorer` agent, web pages to the `web-fetch` agent. Give each agent one question. Ask for the exact source of each fact.
7. If only the user can answer a question, ask it when it comes up. Write the answer to the notes as `[user]`.
8. Write the notes during the work, not at the end. Use the format below, in Caveman shorthand.
9. Stop when the remaining `[open]` lines need the user, a test in code, or a later date.
10. Add one line to `.agent-local/activeContext.md`: the topic, the path of the notes, and "read before work on <topic>".

## Notes Format

```text
# <Topic> research

Status: research only, <date>. No code.
Decision: <what the research must support>

## Recommendation
- [prop] <option>: <reason>. Not <alternative>: <reason>.

## <Area>
- [user] <what the user said or decided> (<date>)
- [fact] <statement> (<URL | path:line | query on test>)
- [prop] <proposal>: <reason>
- [open] <question> -> <what the answer decides>

## Before coding
- <test or check>: <what it proves>
```

## Hard Rules

- Each `[fact]` has its source on the same line. A claim without a source is `[open] not checked: <claim>`.
- A `[prop]` becomes `[user]` only when the user says so. Silence is not approval.
- If two sources conflict, write both and mark the line `[open]`.
- Do not change project files outside `.agent-local/`. If the user wants to build the result, invoke `grill`.

## Definition of Done

- [ ] The reply starts with the recommendation. Then it gives the open questions and the checks before coding.
- [ ] Each `[fact]` has a source. Facts that can change come from a current source.
- [ ] Notes written, and `activeContext.md` points to them.
