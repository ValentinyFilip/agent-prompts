# Optional Add-Ons

Not part of the v4 core. Copy a file to `~/.claude/rules/` to enable it. Each file loads in every session (no `paths:`), so it costs always-loaded context.

- `open-pets.md`: OpenPets desktop companion via MCP (status, reactions, speech bubbles). Carried over from v3, plus one install line. About 2.6 KB.
- `wayfinder.md`: multi-session planning map before `spec`. Needs the `/wayfinder` skill. Ported from v3 `spec-mode-engine.md`, with pointers changed to v4 skills.

Not ported: `sharp-codemode.md`. It depends on the v3 itixo roles and on the v3 boot sequence (`boot-index`, `steering-sections`), so it is not self-contained.
