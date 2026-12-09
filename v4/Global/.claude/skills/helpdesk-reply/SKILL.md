---
name: helpdesk-reply
description: Use to write a reply to a client in a helpdesk ticket - after a fix, after an analysis, or to ask the client questions before the work starts. Input is the ticket text and what changed. Output is a reply ready to paste, in the language of the ticket. Never sends it.
---

# Helpdesk Reply

## Steps

1. Get the input:
   - the ticket text (the user pastes it),
   - what changed: commit, diff, or the GRILL block and the final report of the task,
   - the version and the environment: test, production, or not released.
   If the reply needs a missing item, ask for it.
2. Read `references/examples.md`. Match the greeting, the sign-off, the length, and the tone of the examples.
3. Select the reply type:
   - Fix: what we found, what we changed, where and from when it applies, what the client checks.
   - Analysis: what we found, the options with their effect, the decision we need from the client.
   - Questions: what we need from the client before we start, as a numbered list.
4. Write in the language of the ticket. For Czech, obey the `controlled-czech` skill.
5. Use the words of the client and of the application screens. Do not use code names.
6. State only verified facts. If the change is not on production, or nobody tested it with real data, say so.
7. Show the reply in one `text` block, ready to paste. Under the block, list the assumptions and the facts that you did not verify, one line each.

## Template (Czech)

```text
Dobrý den,

<Co jsme zjistili: příčina v 1–2 větách, slovy klienta.>

<Co jsme změnili, nebo co navrhujeme.>

<Kde a od kdy to platí: verze, testovací nebo produkční prostředí, nebo kdy nasadíme.>

<Co prosíme ověřit nebo doplnit: číslovaný seznam, nejvýše 3 body.>

S pozdravem
```

## Hard Rules

- No internal names: classes, files, branches, tables, SQL, commit hashes. No colleague names that the client did not use.
- No date and no behavior that nobody confirmed.
- No blame on the client or on a third party. State the cause as a fact.
- A fix reply has 150 words or fewer, unless the user asks for more.
- Formal form of address (Czech: "vy", "prosíme", "ověřte").
- Never send or post the reply. The user copies it.

## Definition of Done

- [ ] Reply type selected and the template followed.
- [ ] No internal names, no unconfirmed promise.
- [ ] Assumptions and unverified facts listed under the reply.
