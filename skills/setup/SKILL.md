---
name: setup
description: Install or update the user-level files of the playbooks plugin (CLAUDE.md and rules/) in ~/.claude. Run it after the plugin install and when the BOOT line says that the rules differ.
disable-model-invocation: true
---

# Setup

A plugin cannot load `CLAUDE.md` and `rules/`, so a script copies them to `~/.claude`.

## Steps

1. Compare each file in `${CLAUDE_PLUGIN_ROOT}/user-config/` (`CLAUDE.md`, `rules/*.md`) with the file in `~/.claude`. Show the user which files are new or changed. If a local file has text that the plugin does not have, show it and wait for the approval, because the script overwrites it.
2. Run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/user-config/install.ps1"`. It makes a backup first.
3. Show each `WARNING` line. Remove old copies only after the user approves.
4. Compare the permissions in `${CLAUDE_PLUGIN_ROOT}/user-config/settings.permissions.json` with `~/.claude/settings.json`. Propose the missing rules. Do not write them without approval.
5. Tell the user to start a new session.
