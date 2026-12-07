# Caveman Compression (dual-file mode and `.agent-local/`)

Source `<base>.original.md` -> target `<base>.md`. Never modify, rename, or delete the original. Never create a backup file.

## Copy Exactly

- The six-field frontmatter block, byte for byte.
- All headings and their hierarchy.
- Fenced and indented code blocks, inline code.
- URLs, link targets, paths, commands, identifiers, config keys, endpoints, environment variables.
- Product names, proper nouns, dates, versions, numbers, units, quoted errors, log messages.
- EARS keywords: `WHEN`, `WHILE`, `IF`, `THEN`, `WHERE`, `SHALL`, `SHALL NOT`, `MAY`.
- List nesting, table structure, diagrams, document order.

## Compress Prose Only

1. Drop articles, auxiliary verbs, filler, hedges, repetition.
2. Use fragments, keywords, `->`, `+`, `==`.
3. Keep every requirement, prohibition, permission, condition, exception, dependency, rationale, scope boundary.
4. Keep `MUST`, `SHALL`, `MUST NOT`, `SHALL NOT`, `SHOULD`, `MAY` distinct.
5. Keep at least one example for each distinct behavior.
6. Add no fact, advice, or interpretation.

Example: `If the network is slow, increase the timeout.` -> `Slow network -> raise timeout.`

## Check Before and After Write

1. Original byte-for-byte unchanged.
2. Frontmatter identical: run the validator on `<base>.md`. It compares the sibling original.
3. Every technical fact and normative constraint present and not contradicted.
4. Target is the sibling `<base>.md`.
5. Re-read both files and repeat checks 2 and 3.
