# <Project Name>

Project facts only. Global rules are in `~/.claude/`. Playbooks are in the `playbooks` plugin.

## Facts

- Solution: `<path/to/Solution.slnx>`
- Build: `<dotnet build ...>`
- Test: `<dotnet test ...>`
- Checks before done: `scripts/check.ps1`. The Stop hook runs it.
- Run and try the app: `.claude/skills/verify/SKILL.md`.
- Review criteria: `REVIEW.md`.

## Steering

Durable project rules are in `.steering/`. The SessionStart hook prints the index. Select and read files with the `grill` skill. Write them only with the `steering-write` skill.

## Local Tools

Semantic code tools: `.agent-local/local-tools.md`. The `investigate` skill reads it.
