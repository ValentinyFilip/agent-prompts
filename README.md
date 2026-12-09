# Promps

This repository holds a rule set for AI coding agents: playbooks (skills), path-scoped rules, and hooks for Claude Code, with a port for Google Antigravity. It also holds the iterations that led to the current rule set.

## Directories

| Directory | Status | Content |
|---|---|---|
| `v1` | superseded | first draft of the rule files, ungrouped, no install layout |
| `v2` | superseded | grouped `Global`/`Project`/`Prompts` layout, supported Cline |
| `v2-claude` | superseded | `v2` adapted for Claude Code only |
| `v3` | superseded | `v2-claude` plus optional delegation to the itixo plugin |
| `v4` | **current** | playbooks + hooks, one main agent, Antigravity port, Claude Chat helpdesk setup |

Use `v4`. Earlier directories stay in the repository as history. Do not install them.

## v4 in short

- **One main agent** does the work. Subagents (`reviewer`, `explorer`) are only for context isolation.
- **Always loaded: about 3.6 KB.** `CLAUDE.md` (precedence, hard rules, playbook list) and `rules/playbooks.md`. v3 loaded about 70 KB.
- **Playbooks are skills.** The agent sees only their `description` and loads the body when it invokes one: `grill`, `vibe`, `spec`, `tdd-task`, `steering-write`, `investigate`, `review`, `memory-tidy`, `helpdesk-reply`, `release`, `db-query`.
- **Hooks enforce the rules that must always hold:** no file edit before `vibe` or `spec`, no `.steering/`/`.specs/` write or package install without an approval marker, build after a `.cs` edit, steering index and `BOOT:` line at session start.
- **Google Antigravity:** the same skills and hook scripts, plus Antigravity files in `v4/Antigravity/.gemini/`. Install with `v4/Antigravity/install.ps1`.
- **Claude Chat:** the `helpdesk-reply` skill as a ZIP, project instructions in `v4/Chat/`, and a linked knowledge folder.

See `v4/README.md` for installation, the hook reference, the v3 to v4 mapping, and the tests.

## Other files

| File | Content |
|---|---|
| `CLAUDE.md` | Project instructions for agents that work in this repository |
| `agent-table.md` | Model and reasoning-effort choice for each spec phase (from v3) |
| `providers.json`, `cline_mcp_settings.json` | Provider and MCP server settings for Cline (from v2) |
| `UserStories/` | User story drafts |
