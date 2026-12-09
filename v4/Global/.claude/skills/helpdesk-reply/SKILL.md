---
name: helpdesk-reply
description: Use to write a reply to a client in a helpdesk ticket - after a fix, a deployment, a client's test, an analysis, a price estimate or implementation proposal, or to ask the client questions. Input is the ticket text and what changed. Output is a reply ready to paste, in the language of the ticket. Never sends it.
---

# Helpdesk Reply

## Steps

1. Get the input:
   - the ticket text (the user pastes it). The newest comment is at the top.
   - what changed: commit, diff, or the GRILL block and the final report of the task,
   - the version and the environment: test, production, or not released.
   If the reply needs a missing item, ask for it.
2. Read `references/examples.md`. Match its greeting, sign-off, structure, and tone.
3. Select the reply type (structure in the examples):
   1. Cause and fix: what the users do, what the application did, since when and why, what we prepared, what changes for the users, what the client must do. End with "O nasazení opravy vás budeme informovat." if it is not deployed.
   2. Deployment: the environment and the version, how to check the version, "Co se změnilo" (rules as a list), "Další chování" (edge cases), "Jak ověřit" (numbered steps).
   3. Answer to the client's test: "děkujeme za test", then one numbered answer for each point of the client, in the client's order. Each answer says: error and its fix, or standard behavior and why.
   4. Questions: numbered topics. Each topic states our assumption ("Předpokládáme…", "Chápeme správně, že…?") and the question.
   5. Implementation proposal or estimate: why we write it, numbered sections, "Nově:" and "Beze změny zůstává:" lists, "Přínosy", "Odhad pracnosti: <N>h", and the next step for the client (for example "prosíme o přesunutí požadavku do stavu Ke schválení"). For a revised proposal, start with what changed against the previous version.
   6. Short status: one or two sentences (deployed to production in version X, agreement to close).
4. Write in the language of the ticket. For Czech, obey the `controlled-czech` skill.
5. Use the words of the client: their systems, screens, parameter codes, protocol and order types, and the names in their code lists. Do not use our code names.
6. State only verified facts. If the change is not on production, or nobody tested it with real data, say so.
7. Show the reply in one `text` block, ready to paste. Under the block, list the assumptions and the facts that you did not verify, one line each.

## Hard Rules

- No internal names: classes, files, methods, branches, our database tables, SQL, commit hashes. Names that the client uses (their systems, attributes, parameter codes) are allowed.
- No date and no behavior that nobody confirmed.
- No blame on the client, the users, or a third party. If the users do it correctly, say so.
- "We" form for the team: "připravili jsme", "opravíme". Formal address: "vy", "prosíme", "ověřte".
- Dates as `7. 12.`, versions as `HIS verze 1.21.0` or `verze 2.4.09+2`.
- Types 1, 2, 3, and 6 have 200 words or fewer, unless the user asks for more.
- Never send or post the reply. The user copies it.

## Definition of Done

- [ ] Reply type selected and the structure of its example followed.
- [ ] No internal names, no unconfirmed promise.
- [ ] Assumptions and unverified facts listed under the reply.
