# Playbooks

A Claude Code plugin: playbooks (skills), read-only review and explorer agents, and guard hooks. It also has a port for Google Antigravity and a skill for Claude Chat.

One main agent does the work itself. Playbooks give it the procedures. Hooks enforce the rules that must always hold. Subagents are used only for context isolation.

## Install

Requirements: Windows PowerShell 5.1 or later, Python 3.11 or later, and the skills `ponytail:ponytail`, `controlled-czech:controlled-czech`, and `simple-english`.

1. Add the marketplace and install the plugin:

   ```text
   /plugin marketplace add git@gitlab.com:valentinyfilip-group/agent-prompts.git
   /plugin install playbooks@agent-prompts
   ```

2. Start a new session and run `/playbooks:setup`. A plugin cannot load `CLAUDE.md`, `rules/`, or permissions, so this skill copies the files to `~/.claude` and proposes the permission rules.
3. If `~/.claude` has the skills, agents, or hooks from the time before the plugin, remove them there and in `settings.json`. If you keep them, each hook runs two times. The setup lists them.
4. Start a new session. The `BOOT:` line shows that the hooks run.
5. In each repository, run `/playbooks:setup-project`. It creates `CLAUDE.md`, the project folders, and all other files from `templates/project/`, or updates an old `CLAUDE.md`. It never overwrites a file, and it tries the build on a clone first.

After a change of the setup or of the model, run `/doctor prompt-audit` and `claude auto-mode critique`.

## Update

- The plugin has no `version`, so each pushed commit is a new version. Run `/plugin marketplace update agent-prompts`, or turn on auto-update for the marketplace in `/plugin`. Git needs an SSH key that works without a prompt.
- If an update changes `user-config/`, the `BOOT:` line tells you to run `/playbooks:setup`.
- To try local changes, run `claude --plugin-dir <this repository>`.

## Layout

```text
.claude-plugin/     plugin.json, marketplace.json (this repository is the marketplace and the plugin)
skills/             the playbooks: grill, vibe, spec, tdd-task, steering-write, investigate, research, review,
                    review-security, db-query, monitoring, release, memory-tidy, tasks, setup, and setup-project
agents/             reviewer, security-reviewer, explorer (read-only)
hooks/              hooks.json and the scripts (agent-io.ps1: shared Claude Code / Antigravity I/O)
user-config/        CLAUDE.md, rules/, permissions: the setup copies them to ~/.claude
antigravity/        Antigravity files and install.ps1
chat/               helpdesk-reply skill and project instructions for Claude Chat
templates/project/  files for a target repository, used by setup-project
optional/           open-pets, wayfinder (not part of the plugin)
tests/              hook dry-run, validator samples
```

The usual order of a task:

```text
grill -> vibe                           default: fixes, refactors, edits in one project
grill -> spec -> tdd-task (per task)    new feature, migration, change across projects
         ... -> review                  before a commit of non-trivial work
```

The versions before the plugin are in git: tags `v1`, `v2`, `v2-claude`, `v3`, `v4`. The v3 to v4 mapping is in `v4/README.md` at the tag `v4`.

## Hooks

| Hook | Event | Effect |
|---|---|---|
| `session-start-steering-index.ps1` | SessionStart | Gives Claude each `.steering/*.md` (no `*.original.md`) with `applies_to` and `description`, `activeContext.md`, and the open items of `sessionProgress.md`. Shows the user a one-line `BOOT:` summary (steering files, files without `description`, activeContext size, open items). If the text is truncated, it suggests `memory-tidy` |
| `pre-tool-guard.ps1` | PreToolUse | Blocks without a marker: `.steering/`/`.specs/` writes by file tools, shell writes whose target is under these folders, marker creation by the agent, and installer commands (`dotnet add package`, `npm install`, `pip install`, `yarn add`, and more) at the start of a command segment. Text in quotes, `echo`, `grep`, and commit messages is not blocked. Playbook gate: blocks file-tool edits and shell writes to project source files (redirect, `sed -i`, `Set-Content`, `cp`, and more; except `.agent-local/`) until the session transcript shows a `vibe`, `spec`, `tdd-task`, `steering-write`, `setup`, or `setup-project` skill call. `grill` alone does not open the gate |
| `validate-steering.ps1` | PostToolUse | Runs `validate_frontmatter.py` on each written `.steering/`/`.specs/` file. Exit 2 sends errors to Claude |
| `stop-check.ps1` | Stop | When Claude finishes and the working tree changed since the last passed check: runs `scripts/check.ps1`, or else builds each project with a changed `*.cs` file. In a session that edited code (a file tool edit or a shell write outside `.agent-local/`, `.steering/`, `.specs/`, and `*.md`), it also checks the Definition of Done items that no other hook enforces: `grill` ran, `ponytail` active (Skill call or its SessionStart hook), and a `.agent-local/*.md` file written after the session started. A failure sends Claude back (exit 2) with the missing items. After 3 failed runs in a row, Claude stops and the user gets a message. |
| `post-edit-build.ps1` | PostToolUse | Claude Code and Antigravity. After a `*.cs` edit, builds the nearest `*.csproj`. Reports errors only. In Claude Code it gives the error at once, the Stop hook checks the whole change at the end. |
| `db-guard.ps1` | PreToolUse (`mcp__.*(sql\|cross_db).*`) | Claude Code only. Blocks a query on a production database if the same query text (whitespace, case, and a trailing `;` ignored) did not run on a non-production connection in this session. Production: `.agent-local/db-environments.json` (`{"production": ["hewa_prod", "FamaPlus"]}`, whole-name regex on `databaseName` or `connectionId`), else a name with `prod` or `live`. A damaged file blocks. The user's approval of production stays a `db-query` rule. `sqlcmd` and `psql` in a shell are not checked |
| `search-hint.ps1` | PostToolUse (`Grep\|Bash\|PowerShell`) | Claude Code only. Never blocks. After a grep for a PascalCase C# name in C# files, adds a reminder of the Rider tools (`search_symbol`, `find_usages`, `find_implementations`). Only if `.agent-local/local-tools.md` exists. At most 3 times per session |

## Approval Markers

The `pre-tool-guard` hook blocks these calls (exit 2) unless a marker exists:

- a write to `.steering/` or `.specs/` by a file tool, or by a shell command whose write target is in these folders: marker `.agent-local/approve-steering`;
- an installer command at the start of a command segment: marker `.agent-local/approve-install`.

The agent halts and asks. After you approve, create the empty marker file in the repository:

- CLI: type `! touch .agent-local/approve-steering` in the Claude Code prompt.
- Desktop app (Code tab): use your own terminal or File Explorer. In the desktop app, `!` does not run a shell command. The text goes to the agent as a chat message.

The marker is in the session root (the folder where the session started), also when the agent writes in a git worktree.

`approve-install` is one-shot. `approve-steering` approves for 30 minutes each `.steering/` or `.specs/` document whose path the agent listed in its last turn before your reply (the message that you approved), and the document of the first write. The hook deletes the marker at the first write and writes the approved documents to `.agent-local/approve-steering.granted`. In this time, the agent can write these documents again (fixes after validator errors) and their dual-file pairs (`<base>.original.md` and the compressed `<base>.md`). A document that the agent did not list needs a new marker. Security trade-off: the agent writes the list, so read the paths in the message before you create the marker. Antigravity has another transcript format, so there one marker still approves one document. The hook blocks the agent from creating a marker or the grant file. A checkbox tick (`- [ ]` to `- [x]`) in `tasks*.md` needs no marker.

Tested on 2026-12-07:

- CLI v2.1.336: a `!` command fires no hook (no UserPromptSubmit, PreToolUse, or PostToolUse), so the guard does not block your marker.
- Why not `permissionDecision: "ask"`: in auto mode, Claude Code ran an "ask" call without a prompt, so it gave no protection.

## Local Memory Archive

The SessionStart hook loads `.agent-local/activeContext.md` and `.agent-local/sessionProgress.md` into each session. These files grow: one project had 2,203 lines of progress, 442 of them done items.

Run the `memory-tidy` skill ("tidy the memory") to shrink them. It moves done items and closed work to `.agent-local/archive/<date>/`. It never deletes. The script `memory-tidy/scripts/archive_done.py` moves the `- [x]` items. Claude moves the closed prose sections.

Claude does not load the archive:

- The SessionStart hook reads only the two active files.
- `.agent-local/` is in `.gitignore`, so the Grep tool skips it.
- `memory-tidy` removes each pointer to the archive from the active files.

## Projects and Tasks

Two personal files. They stay on your computer and are not in this repository:

- `~/.claude/rules/projects.md`: project codes, paths, and purposes. It loads in every session. `setup-project` asks for the codes and writes the lines. One repository can have more codes.
- `~/.agent-local/tasks.md`: tasks and tickets of all projects. It loads only through the `tasks` skill. It is not in `~/.claude`, because the playbook gate lets `.agent-local/` through. The steps of the current work stay in `.agent-local/sessionProgress.md` of the project.

## Dual-File Mode (Optional)

By default `steering-write` writes one normal Markdown file per steering or spec document. If `.steering/.dual-file` exists, it keeps a pair: `<base>.original.md` in ASD-STE100 for humans and `<base>.md` in Caveman shorthand for the agent.

| | Single-file (default) | Dual-file |
|---|---|---|
| Tokens per read | Full prose | Fewer (Caveman prose), not measured |
| Write cost | One write, one approval | Two writes, one approval, a compression step |
| Drift risk | None | Compression can drop or change a fact. The validator checks only frontmatter parity, not facts. |
| Human review | The file the agent reads | The original, not the file the agent reads |

Use dual-file mode only if the steering set is large and is read in many sessions.

## Google Antigravity

The playbooks also run in Antigravity (CLI 1.5 or later: skills need 1.1.12, the `PreInvocation` hook needs 1.4.11). Some parts are shared, the rest has its own Antigravity file.

| Part | Source | Antigravity target |
|---|---|---|
| Skills (shared, same files) | `skills/`, `chat/helpdesk-reply/` | `~/.gemini/config/skills/` |
| Hook scripts (shared, `-Agent antigravity`) | `hooks/*.ps1` | `~/.gemini/config/hooks/` |
| Global rules file | `antigravity/.gemini/GEMINI.md` | `~/.gemini/GEMINI.md` |
| Rules (`trigger: always_on` or `trigger: glob` + `globs: "a, b"`) | `antigravity/.gemini/config/rules/` | `~/.gemini/config/rules/` |
| Subagents (read-only tools, `commandExecutionPolicy: off`) | `antigravity/.gemini/config/agents/` | `~/.gemini/config/agents/` |
| Hook registration (`{{GEMINI_HOME}}` -> real path) | `antigravity/.gemini/config/hooks.json` | `~/.gemini/config/hooks.json` |
| `simple-english`, `controlled-czech`, `ponytail` | `~/.claude` (copied if not there) | `~/.gemini/config/skills/` |

```text
pwsh -NoProfile -File antigravity/install.ps1 [-GeminiHome <dir>]
```

The installer backs up `~/.gemini/config` and `GEMINI.md` first. It stops if `hooks.json` has hooks that are not from this repository.

When you change a rule or `user-config/CLAUDE.md`, change the Antigravity file in `antigravity/.gemini/` too. Skills and hook scripts need no second change.

The hooks share `hooks/agent-io.ps1`. It converts the Antigravity input (`toolCall`, `transcriptPath`, `workspacePaths`) and output:

- Block: exit 0 with `{"decision": "deny", "reason": ...}` (not exit 2).
- Build and validator errors: Antigravity ignores `PostToolUse` output. The hook writes the errors to `%TEMP%/v4-hook-feedback-<conversationId>.txt`. `antigravity-feedback.ps1` (`PreInvocation`) injects them before the next model call.
- Playbook gate: Antigravity has no Skill tool. The agent reads `skills/<name>/SKILL.md` with `read_file` or `view_file`. The gate looks for that read, or for `/<name>` typed by the user. In JetBrains Air (ACP), `transcriptPath` is the conversation database `conversations/<id>.db`. The hook then reads `brain/<id>/.system_generated/logs/transcript.jsonl`.
- Boot: Antigravity has no user-visible `SessionStart` message. The agent gets the `BOOT:` line and shows it in its first reply.
- Project rules: Antigravity reads `AGENTS.md` or `GEMINI.md` in the repository, not `CLAUDE.md`. If the repository has only `CLAUDE.md`, the SessionStart hook gives its text to the agent.

Tested on 2026-12-09 with CLI 1.5.27: an edit without a playbook is blocked, an edit after `vibe` is allowed, and a build error reaches the agent as `HOOK FEEDBACK`.

## Claude Chat (Helpdesk)

Claude Chat (the Chat tab of the desktop app or claude.ai) does not read `~/.claude`, hooks, or rules. Only skills and project settings work there. Only `helpdesk-reply` is useful in Chat: it needs no repository.

1. Build the skill ZIP. The ZIP must contain the skill folder with `SKILL.md` in it. Run in PowerShell, in the repository root:

   ```powershell
   Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path 'chat/helpdesk-reply').Path, "$PWD/helpdesk-reply.zip", 'Optimal', $true)
   ```

2. Upload the ZIP in Settings > Capabilities > Skills. Code execution must be on. Upload `controlled-czech` the same way.
3. Create a Chat project "Helpdesk". Paste the text of `chat/helpdesk-instructions.md` into the project instructions.
4. Link a knowledge folder to the project. Use a separate folder, not `Downloads` or a repository: Claude reads all files in it.

   ```text
   Documents/Helpdesk-znalosti/
     README.md               rules of the folder
     znalosti-his-hema.md    stable knowledge: systems, modules, protocols, terms, statuses, code-to-client names
     zadani/                 client requirements for open tickets
     analyzy/                our analyses and implementation proposals for open tickets
   ```

   Name files by ticket number (`HDIT202651703-vyrazovani-sklepu.md`). Move the files out of the folder when the ticket is closed. Do not add personal data of tenants, passwords, or keys.

`helpdesk-reply` is not in the plugin, because claude.ai also syncs the uploaded skill to Claude Code and it would appear two times.

The uploaded skill is a copy. After you change `helpdesk-reply` in this repository, build and upload the ZIP again. Files in the linked folder need no upload.

## Tests

```text
python skills/steering-write/scripts/validate_frontmatter.py --all tests/valid
python skills/steering-write/scripts/validate_frontmatter.py --all tests/invalid
claude plugin validate .
pwsh -NoProfile -File tests/setup-project.ps1
python skills/memory-tidy/scripts/archive_done.py --self-test
```

Hook dry-run: run `pwsh -NoProfile -File tests/hooks-dryrun.ps1`. It builds a throwaway project in `%TEMP%`, runs allow and block cases for each hook, removes the project, and exits 0 if all cases pass. Add `-Hooks <dir>` to test other copies.

The validator: the valid set exits 0. The invalid set exits 1. It reports wrong field order, unquoted values, bad tags, an invalid date, a missing blank line, pair drift, a missing counterpart, and a duplicate `id`.
