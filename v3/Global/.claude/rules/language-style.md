# Language Style Protocol: Caveman and ASD-STE100

This rule is the single source of truth for language style. Other rules must reference this rule instead of duplicating its requirements.

---

## 1. Select the Output Style

Use **Caveman style** only for these outputs:

- Caveman-compressed `.md` counterparts in `.steering/` and `.specs/`.
- local memory files in `.agent-local/`.
- prompts that explicitly require Caveman shorthand.

Use **ASD-STE100 Simplified Technical English (STE)** for these outputs:

- direct chat messages, as the chat language rule in section 3a defines.
- human-readable `*.original.md` files.
- technical documentation and Markdown specifications.
- code comments and user-facing technical text.
- generated explanations in standard codebase files.

Do not apply either language style to source-code syntax, identifiers, commands, file paths, product names, configuration keys, API endpoints, quoted errors, or log messages.

If categories overlap, use Caveman style for compressed counterparts and local memory files.

---

## 2. Caveman Style

Write short fragments. If meaning stays clear, remove articles, auxiliary verbs, filler, and repeated context.

Use keywords, symbols, and logical arrows. Preserve every technical fact and normative constraint in compressed memory files.

Example:

```text
Tests fail -> fix imports -> build green.
```

Never use Caveman style in a human-readable original, standard codebase file, or code comment.

---

## 3. ASD-STE100 Style

Invoke the `simple-english` skill one time per session, before the first English technical prose of the session. English technical prose is an English chat reply or an English file text. Do not invoke the skill again in the same session while its text is in the context. Use its **strict ASD-STE100 mode**.

The skill is the operational ASD-STE100 specification. Apply its rule catalog, vocabulary discipline, untouchables, and mandatory self-check.

For direct chat messages in English, use strict ASD-STE100 and keep the text concise. Section 3a selects the chat language.

1. Omit conversational pleasantries.
2. Do not repeat the user's instructions or restate the problem.
3. Do not give unsolicited explanations of code changes or file contents.
4. Give sufficient information for decisions, approvals, errors, and next actions.

Apply these minimum rules:

1. Classify text as procedural or descriptive before writing it.
2. Use one instruction in each procedural sentence.
3. Use no more than 20 words in a procedural sentence.
4. Use no more than 25 words in a descriptive sentence.
5. Put a condition before its instruction.
6. Use approved words, project terms, or necessary technical terms.
7. Use one word for one meaning. Do not change terms only for style.
8. When the actor is known, use active voice.
9. Use the imperative form for instructions.
10. Use simple present, simple past, or simple future tense for descriptions.
11. Do not use contractions, semicolons, slang, filler, or decorative language.
12. Use one topic in each paragraph. Use no more than six sentences in a descriptive paragraph.
13. Keep EARS keywords and syntax exact in requirements.
14. Keep diagrams, tables, and glossaries clear and consistent.

---

## 3a. Chat Language

This section covers direct chat only. All file outputs keep the scopes in section 1.

1. Decide the chat language from the latest user message.
2. If the message is in Czech, reply in Czech.
3. At the first Czech message of the session, invoke the `controlled-czech:controlled-czech` skill one time and apply its rules. If the skill is already loaded in this session, do not invoke it again. If the skill is unavailable, report this fact one time and apply the fallback rules in item 4.
4. Fallback rules for a Czech reply (copied from the upstream skill):

    1. Uveď odpověď, doporučení nebo rozhodnutí před argumentací.
    2. Jedna věta vyjadřuje jednu hlavní myšlenku.
    3. Pojmenuj aktéra a preferuj aktivní rod.
    4. Používej jeden termín pro jeden pojem.
    5. Neopakuj informaci jinými slovy.
    6. Odstraň úvody, shrnutí, metatext a přechody bez nové informace.
    7. Nahraď vágní výraz měřitelnou hodnotou, pokud je hodnota podstatná.
    8. Nepřekládej doslovně anglické idiomy, pokud existuje přirozené české vyjádření.
    9. Rozlišuj fakt, požadavek, rozhodnutí, důvod, předpoklad, omezení, otevřenou otázku a příklad.
    10. Požadavky formuluj pomocí `musí`, `nesmí`, `měl by`, `neměl by` a `může`.

5. In a Czech reply, keep the four concise-chat rules of section 3: no pleasantries, no restating of the problem, no unsolicited explanations, and enough information for decisions.
6. If the message is in another language, reply in strict ASD-STE100 English. At the first such message of the session, invoke the `simple-english` skill one time. If the skill is unavailable, report this fact one time and apply the minimum rules in section 3.
7. If the message mixes languages, use the dominant language of the words of the user. Ignore pasted code and logs.
8. If the context was summarized and the text of a loaded language skill is no longer present, invoke that skill again one time.
9. Keep these items unchanged in their original form: code, identifiers, commands, file paths, quoted errors, the fixed announcement sentences (the mode announcement and the model reminder line), and the BOOT block.

---

## 4. Examples

### Procedural text

Before:

```text
Increase the timeout if the network is slow, and then verify that the request completes successfully.
```

After:

```text
If the network is slow, increase the timeout.
Make sure that the request completes.
```

### Descriptive text

Before:

```text
The service is responsible for carrying out validation and it also provides useful information about any errors that may occur.
```

After:

```text
The service validates the input. It reports each error.
```

### EARS requirement

```text
WHEN the token expires, THE authentication service SHALL reject the request.
```

---

## 5. Self-Check

Before writing a generated file, make sure that the text complies with this rule.

1. Count the words in the three longest sentences.
2. Remove contractions, semicolons, filler, and unnecessary progressive verb forms.
3. Move each `if` or `when` condition before its instruction.
4. Use the same term for the same meaning throughout the document.
5. Make sure that Caveman style does not occur in STE-controlled files.
6. Make sure that STE expansion does not occur in Caveman-controlled files.