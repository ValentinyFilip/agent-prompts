# Path Mapping (`.steering/`)

`<ext>` is `.md` in single-file mode. In dual-file mode each base has `<base>.original.md` and `<base>.md`.

| Document covers | Base |
|---|---|
| Global product scope, business domains, feature catalog | `.steering/product` |
| Global tech stack, frameworks, runtimes, build commands | `.steering/tech` |
| Monorepo layout, solution projects, directory conventions | `.steering/structure` |
| Global system architecture, diagram, data strategy | `.steering/architecture` |
| Target future state, migration stages, deprecation rules | `.steering/vision` |
| Sub-project domain rules, lifecycle, jobs, feature slices | `.steering/projects/<scope>/<scope>` |
| Sub-project architecture deep-dive | `.steering/projects/<scope>/<scope>-architecture` |
| Sub-project tech stack and configuration | `.steering/projects/<scope>/<scope>-tech` |
| External service integration, raw schema, API contract | `.steering/externals/<scope>/<scope>-glossary` |

Rules:

- `<scope>` is one lowercase kebab-case path segment.
- A sub-project always uses `<scope>` as directory name and file name.
- Never write `.steering/projects/<scope>.md` or `.steering/projects/<scope>/project.md`.
- On create, refuse if the target exists. Use update instead.

Example: `project/acme-billing` -> `.steering/projects/acme-billing/acme-billing.md`.
