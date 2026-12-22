# Claude Code Rule Set (v4): Playbooks

v4 replaces the v3 "orchestrator + itixo agents" design with a playbook design. One main agent does the work itself. Skills (playbooks) give it the procedures. Path-scoped rules give it the language conventions. Hooks enforce the rules that must always hold. Subagents are used only for context isolation: independent review and broad repository exploration.

## Why

- v3 loaded about 70 KB of rules into every session through `@` imports, and about 100 KB with the files that the boot sequence read (`itixo-integration.md`, project files). Most of it was procedure for situations that the task did not have. v4 loads about 3.6 KB (`CLAUDE.md`, `rules/playbooks.md`, `Project/CLAUDE.md`). A skill body loads only when its `description` matches the task.
- v3 enforced "always" rules with prose (boot evidence block, self-checks). Prose is not reliable. v4 moves these rules to hooks and a validator script, which cannot be skipped.
- v3 forced delegation of every search, edit, and test to itixo agents. Each hand-off lost detail and cost tokens. v4 lets the main agent edit, search, and test directly.
- v3 had an "if plugin present / if absent" branch in almost every rule file. v4 has no plugin dependency and no such branch.
- Maintenance is local. If Claude does a step incorrectly, you correct one playbook. You do not search nine rule files for the conflict.
- Skills are files in git. You can version them, share them, and test them.
- A playbook gives steps, checks, and a Definition of Done. You can verify a step. You cannot verify a persona ("you are a senior architect").

## How It Works

1. Only a small set of files is always loaded: `CLAUDE.md` (precedence, hard rules, the playbook list) and `rules/playbooks.md` (how to obey a playbook).
2. A playbook is a skill. At session start, Claude sees only the `description` of each skill ("Use when..."). Claude selects the playbook from this text.
3. Claude loads the skill body only when it invokes the skill. Templates and long references are in `references/` and load only when a step names them. A script does the deterministic steps, for example the frontmatter validation.
4. Hooks, deny rules, and CI enforce the rules that must always hold. Text in `CLAUDE.md` is only advice to the model. Hooks block `.steering/` writes without approval, block package installs, block file edits until a playbook ran, run the checks when Claude finishes, and print the steering index at session start. Deny rules block secret files and git commands that discard work. A permission rule asks before `git push`.
5. There are three subagents. `reviewer` and `security-reviewer` review a change that the same session wrote. A review of another developer's PR in a new chat runs without an agent, because that context is already clean. `explorer` keeps the main context small during a large search.

The usual order of a task:

```text
grill -> vibe                           default: fixes, refactors, edits in one project
grill -> spec -> tdd-task (per task)    new feature, migration, change across projects
         ... -> review                  before a commit of non-trivial work
```

## Costs

- A skill starts only if its `description` matches the task. In the first weeks, record each task where a playbook did not start. Then correct the `description`, not the rules.
- Hooks are code. They can break and need maintenance. `tests/hooks-dryrun.ps1` tests them.
- Without delegation, more work stays in the main conversation. For a large search, use `explorer`.
- The design is new. Correct the playbooks from real failures, not from guesses.

## Layout

```text
v4/
  README.md
  Global/.claude/                -> install to ~/.claude/
    CLAUDE.md                    always loaded, 2.4 KB, no @ imports, each rule with its reason
    rules/playbooks.md           always loaded, 0.9 KB, how to obey a playbook
    rules/lang-*.md              path-scoped (paths: frontmatter)
    skills/<name>/SKILL.md       grill, spec, vibe, tdd-task, steering-write, investigate, review, review-security,
                                 memory-tidy, helpdesk-reply, release, db-query, monitoring
    agents/reviewer.md           read-only, opus, used by the review skill for code that the session wrote
    agents/security-reviewer.md  read-only, opus, used by the review-security skill for code that the session wrote
    agents/explorer.md           read-only, for broad exploration
    settings.hooks.json          hooks snippet to merge into ~/.claude/settings.json
    settings.permissions.json    permissions snippet (auto mode, ask on git push, deny rules) to merge into ~/.claude/settings.json
  hooks/*.ps1                    -> install to ~/.claude/hooks/ (agent-io.ps1: shared Claude Code / Antigravity I/O)
  Antigravity/.gemini/           Antigravity-only files: GEMINI.md, config/rules, config/agents, config/hooks.json
  Antigravity/install.ps1        installs them + the shared skills and hook scripts into ~/.gemini
  Chat/helpdesk-instructions.md  project instructions for the Claude Chat project "Helpdesk"
  Project/                       -> copy to the target repository root
    CLAUDE.md                    project facts only
    .agent-local/local-tools.md  semantic tools, why they come first, when grep is correct
    .claude/settings.json        team deny rules (secrets, git commands that discard work, check script)
    .claude/skills/verify/       how to run the app like a user (fill in)
    scripts/check.ps1            all checks before done (fill in), the Stop hook runs it
    REVIEW.md                    what a blocker is in this repository (fill in), the review skill reads it
    .editorconfig                code style that the build checks (new projects)
    Directory.Build.props        Nullable, ImplicitUsings, EnforceCodeStyleInBuild (new projects)
    claude-project-instructions.md  text for a Claude Code Project (threads)
  optional/                      open-pets, wayfinder (not core)
  tests/                         validator sample pairs (valid, invalid)
```

## Install

1. Copy `Global/.claude/CLAUDE.md`, `rules/`, `skills/`, and `agents/` to `%USERPROFILE%\.claude\`. Skip `skills/helpdesk-reply` if the `helpdesk-reply` plugin from claude.ai is active, or the skill appears two times.
2. Copy `hooks/*.ps1` to `%USERPROFILE%\.claude\hooks\`.
3. Merge the `hooks` object of `Global/.claude/settings.hooks.json` and the `permissions` object of `Global/.claude/settings.permissions.json` into `%USERPROFILE%\.claude\settings.json`. Keep your existing hooks and rules. Start a new session and check the rules with `/permissions`.
4. The hook commands use `$HOME` and run through the hook shell (Git Bash on this machine). If your hooks run in `cmd`, change `$HOME` to `%USERPROFILE%`.
5. Remove the v3 files from `%USERPROFILE%\.claude\rules\`: `governance-rules.md`, `itixo-integration.md`, `language-style.md`, `memory-bank.md`, `open-pets.md`, `sdd-tdd-engine.md`, `sharp-codemode.md`, `spec-mode-engine.md`, `steering-contract.md`, `vibe-mode.md`. A rule file without `paths:` loads in every session.
6. Copy `Project/` to the target repository. Fill in `CLAUDE.md`, `scripts/check.ps1`, `.claude/skills/verify/SKILL.md`, and `REVIEW.md`. Copy `.editorconfig` and `Directory.Build.props` only to a new project: in an existing project the style rules can fail the build.
7. Requirements: Python 3.11 or later (validator, standard library only), Windows PowerShell 5.1 or later, the skills `simple-english`, `controlled-czech:controlled-czech`, and `ponytail:ponytail`.
8. After a change of the setup or of the model, run `/doctor prompt-audit` and `claude auto-mode critique`.

## Google Antigravity

v4 also runs in Antigravity (CLI 1.5 or later: skills need 1.1.12, the `PreInvocation` hook needs 1.4.11). Some parts are shared, the rest has its own Antigravity file.

| Part | Source | Antigravity target |
|---|---|---|
| Skills (shared, same files) | `Global/.claude/skills/` | `~/.gemini/config/skills/` |
| Hook scripts (shared, `-Agent antigravity`) | `hooks/*.ps1` | `~/.gemini/config/hooks/` |
| Global rules file | `Antigravity/.gemini/GEMINI.md` | `~/.gemini/GEMINI.md` |
| Rules (`trigger: always_on` or `trigger: glob` + `globs: "a, b"`) | `Antigravity/.gemini/config/rules/` | `~/.gemini/config/rules/` |
| Subagents (read-only tools, `commandExecutionPolicy: off`) | `Antigravity/.gemini/config/agents/` | `~/.gemini/config/agents/` |
| Hook registration (`{{GEMINI_HOME}}` -> real path) | `Antigravity/.gemini/config/hooks.json` | `~/.gemini/config/hooks.json` |
| `simple-english`, `controlled-czech`, `ponytail` | `~/.claude` (copied if not there) | `~/.gemini/config/skills/` |

```text
pwsh -NoProfile -File v4/Antigravity/install.ps1 [-GeminiHome <dir>]
```

The installer backs up `~/.gemini/config` and `GEMINI.md` first. It stops if `hooks.json` has hooks that are not from v4.

When you change a rule or `CLAUDE.md`, change the Antigravity file in `Antigravity/.gemini/` too. Skills and hook scripts need no second change.

The hooks share `hooks/agent-io.ps1`. It converts the Antigravity input (`toolCall`, `transcriptPath`, `workspacePaths`) and output:

- Block: exit 0 with `{"decision": "deny", "reason": ...}` (not exit 2).
- Build and validator errors: Antigravity ignores `PostToolUse` output. The hook writes the errors to `%TEMP%/v4-hook-feedback-<conversationId>.txt`. `antigravity-feedback.ps1` (`PreInvocation`) injects them before the next model call.
- Playbook gate: Antigravity has no Skill tool. The agent reads `skills/<name>/SKILL.md` with `read_file` or `view_file`. The gate looks for that read, or for `/<name>` typed by the user. In JetBrains Air (ACP), `transcriptPath` is the conversation database `conversations/<id>.db`. The hook then reads `brain/<id>/.system_generated/logs/transcript.jsonl`.
- Boot: Antigravity has no user-visible `SessionStart` message. The agent gets the `BOOT:` line and shows it in its first reply.
- Project rules: Antigravity reads `AGENTS.md` or `GEMINI.md` in the repository, not `CLAUDE.md`. If the repository has only `CLAUDE.md`, the SessionStart hook gives its text to the agent.

Tested on 2026-12-09 with CLI 1.5.27: an edit without a playbook is blocked, an edit after `vibe` is allowed, and a build error reaches the agent as `HOOK FEEDBACK`.
## Claude Chat (Helpdesk)

Claude Chat (the Chat tab of the desktop app or claude.ai) does not read `~/.claude`, hooks, or rules. Only skills and project settings work there. Of the v4 playbooks, only `helpdesk-reply` is useful in Chat: it needs no repository.

1. Build the skill ZIP. The ZIP must contain the skill folder with `SKILL.md` in it. Run in PowerShell, in the repository root:

   ```powershell
   Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path 'v4/Global/.claude/skills/helpdesk-reply').Path, "$PWD/helpdesk-reply.zip", 'Optimal', $true)
   ```

2. Upload the ZIP in Settings > Capabilities > Skills. Code execution must be on. Upload `controlled-czech` the same way.
3. Create a Chat project "Helpdesk". Paste the text of `Chat/helpdesk-instructions.md` into the project instructions.
4. Link a knowledge folder to the project. Use a separate folder, not `Downloads` or a repository: Claude reads all files in it.

   ```text
   Documents/Helpdesk-znalosti/
     README.md               rules of the folder
     znalosti-his-hema.md    stable knowledge: systems, modules, protocols, terms, statuses, code-to-client names
     zadani/                 client requirements for open tickets
     analyzy/                our analyses and implementation proposals for open tickets
   ```

   Name files by ticket number (`HDIT202651703-vyrazovani-sklepu.md`). Move the files out of the folder when the ticket is closed. Do not add personal data of tenants, passwords, or keys.

The uploaded skill is a copy. After you change `helpdesk-reply` in this repository, build and upload the ZIP again. Files in the linked folder need no upload.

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

## Dual-File Mode (Optional)

By default v4 writes one normal Markdown file per steering or spec document. If `.steering/.dual-file` exists, `steering-write` keeps the v3 pair: `<base>.original.md` in ASD-STE100 for humans and `<base>.md` in Caveman shorthand for the agent.

| | Single-file (default) | Dual-file |
|---|---|---|
| Tokens per read | Full prose | Fewer (Caveman prose), not measured |
| Write cost | One write, one approval | Two writes, one approval, a compression step |
| Drift risk | None | Compression can drop or change a fact. The validator checks only frontmatter parity, not facts. |
| Human review | The file the agent reads | The original, not the file the agent reads |

Use dual-file mode only if the steering set is large and is read in many sessions.

## Hooks

| Hook | Event | Effect |
|---|---|---|
| `session-start-steering-index.ps1` | SessionStart | Gives Claude each `.steering/*.md` (no `*.original.md`) with `applies_to` and `description`, `activeContext.md`, and the open items of `sessionProgress.md`. Shows the user a one-line `BOOT:` summary (steering files, files without `description`, activeContext size, open items). If the text is truncated, it suggests `memory-tidy` |
| `pre-tool-guard.ps1` | PreToolUse | Blocks without a marker: `.steering/`/`.specs/` writes by file tools, shell writes whose target is under these folders, marker creation by the agent, and installer commands (`dotnet add package`, `npm install`, `pip install`, `yarn add`, and more) at the start of a command segment. Text in quotes, `echo`, `grep`, and commit messages is not blocked. Playbook gate: blocks file-tool edits and shell writes to project source files (redirect, `sed -i`, `Set-Content`, `cp`, and more; except `.agent-local/`) until the session transcript shows a `vibe`, `spec`, `tdd-task`, or `steering-write` skill call. `grill` alone does not open the gate |
| `validate-steering.ps1` | PostToolUse | Runs `validate_frontmatter.py` on each written `.steering/`/`.specs/` file. Exit 2 sends errors to Claude |
| `stop-check.ps1` | Stop | When Claude finishes and the working tree changed since the last passed check: runs `scripts/check.ps1`, or else builds each project with a changed `*.cs` file. In a session that edited code (a file tool edit or a shell write outside `.agent-local/`, `.steering/`, `.specs/`, and `*.md`), it also checks the Definition of Done items that no other hook enforces: `grill` ran, `ponytail` active (Skill call or its SessionStart hook), and a `.agent-local/*.md` file written after the session started. A failure sends Claude back (exit 2) with the missing items. After 3 failed runs in a row, Claude stops and the user gets a message. Installed on 2026-12-18: the Stop runs before that date were other Stop hooks (cozempic, usage summary) |
| `post-edit-build.ps1` | PostToolUse | Claude Code and Antigravity. After a `*.cs` edit, builds the nearest `*.csproj`. Reports errors only. In Claude Code it gives the error at once, the Stop hook checks the whole change at the end. It found 14 build errors in the sessions of 7 to 18 December |
| `db-guard.ps1` | PreToolUse (`mcp__.*(sql\|cross_db).*`) | Claude Code only. Blocks a query on a production database if the same query text (whitespace, case, and a trailing `;` ignored) did not run on a non-production connection in this session. Production: `.agent-local/db-environments.json` (`{"production": ["hewa_prod", "FamaPlus"]}`, whole-name regex on `databaseName` or `connectionId`), else a name with `prod` or `live`. A damaged file blocks. The user's approval of production stays a `db-query` rule. `sqlcmd` and `psql` in a shell are not checked |
| `search-hint.ps1` | PostToolUse (`Grep\|Bash\|PowerShell`) | Claude Code only. Never blocks. After a grep for a PascalCase C# name in C# files, adds a reminder of the Rider tools (`search_symbol`, `find_usages`, `find_implementations`). Only if `.agent-local/local-tools.md` exists. At most 3 times per session |

## v3 to v4 Mapping

| v3 rule or behavior | v4 location | Note |
|---|---|---|
| `CLAUDE.md` precedence order | `CLAUDE.md` Precedence | Kept |
| `CLAUDE.md` §1 `@` imports of 9 rule files | Skills + path-scoped rules | Dropped. Main cause of the 70 KB load |
| Boot sequence (§3) | `session-start-steering-index.ps1` + `grill` steps 1-5 | Deterministic hook. No manual listing |
| Boot evidence block (§3.1) | `BOOT:` line of the SessionStart hook + `Steering:` line of the GRILL block | The hook shows the index summary. The GRILL block shows which steering files Claude read, if a point is unclear |
| Steering read scope (§3.2) | `grill` step 3 | Kept |
| sharp-codemode section reads (§3.3) | Dropped | See `optional/README.md` |
| Model reminder at boot | `spec` Phase 0 | One line, once per session, only when `spec` starts |
| Mode announcement sentences | `grill` step 10 | Mode selected, fixed sentences dropped |
| Halt conditions (Spec) | `spec` Halt Rules | Kept |
| Rule of One | `tdd-task` | Kept |
| Rule of Three | `CLAUDE.md` + `vibe`, `tdd-task` | Kept |
| Steering safety (halt before write) | `steering-write` + `pre-tool-guard.ps1` | Now enforced by a hook |
| Dual-file discipline | `steering-write` dual-file mode | Optional, marker `.steering/.dual-file` |
| `language-style.md` chat rule (§3a) | `CLAUDE.md` Language + `grill` step 0 | `grill` invokes the language skill once per session |
| `language-style.md` file prose (ASD-STE100) | `rules/lang-markdown.md` §1a | Path-scoped to `**/*.md` |
| `language-style.md` Caveman style | `steering-write/references/compression.md` | Kept |
| Dependency lockdown | `CLAUDE.md` + `pre-tool-guard.ps1` | Now enforced by a hook |
| Git checkpoints | `vibe` step 9, `spec` Phase 4, `tdd-task` step 10 | Kept |
| Model/effort reminders at halts | `spec` Phase 0, 3 | Two reminders. No model switch in one session: Sonnet 5.6 cannot read the reasoning of Opus 5.6 |
| Local memory updates (`.agent-local/`) | `vibe` step 8, `tdd-task` step 8 + `stop-check.ps1` | Definition of Done items, now checked by the Stop hook together with the GRILL block and `ponytail` |
| Plugin delegation (§4.12) | Dropped | Main agent works directly |
| Grill gate, 5 points | `grill` GRILL block + `pre-tool-guard.ps1` playbook gate | Kept. The block is shown only with open questions, else one or two sentences. A hook blocks edits until `vibe` or `spec` ran (added after two HEWA sessions skipped the procedure) |
| Question relay from subagents | `grill` Hard Rules | Kept |
| Compliance self-check (§5) | Definition of Done in each skill | Checklists at the point of use |
| Failure report (§6) | Dropped | Hooks block instead of self-reporting |
| Git attribution (§7) | `CLAUDE.md` Hard Rules | Kept |
| `memory-bank.md` | SessionStart hook + `grill` | Dropped as a file |
| `steering-contract.md` §1-4 | `steering-write` + `references/` | Kept |
| `steering-contract.md` §5 write protocol | `steering-write` steps 6-9 | Kept, plus the marker |
| `steering-contract.md` §7 audit | `steering-write` Audit + `validate_frontmatter.py --all` | Now scripted |
| v2 `steering-manager` templates | `steering-write/references/templates.md` | Kept |
| `sdd-tdd-engine.md` Phase 0.5 semantic tools | `investigate` | Kept |
| `sdd-tdd-engine.md` ponytail ladder | `vibe` step 2, `tdd-task` step 2 | Kept |
| `sdd-tdd-engine.md` TDD loop | `tdd-task` | Kept |
| Vision precedence | `CLAUDE.md` Precedence + `grill` step 3 | Kept |
| `spec-mode-engine.md` phases 1-3 | `spec` + `references/` | Kept. Templates added |
| Wayfinder on-ramp | `optional/wayfinder.md` | Optional |
| `vibe-mode.md` | `vibe` | Kept |
| `governance-rules.md` §1 steering governance | `steering-write` | Kept |
| `governance-rules.md` §2 token economy | `investigate` | Kept |
| `governance-rules.md` §5 model protocol | `spec` | Kept |
| `itixo-integration.md` | Dropped | Replaced by `review` and `explorer` |
| Itixo security review lifecycle | `review-security` | Replaced by the skill and the `security-reviewer` agent |
| `open-pets.md` | `optional/open-pets.md` | Optional |
| `sharp-codemode.md` | Dropped | Not self-contained (itixo roles, v3 boot) |
| `lang-csharp.md`, `lang-sql.md` | `rules/` | Unchanged |
| `lang-markdown.md` | `rules/` | Pointers changed, prose style §1a added |
| `Project/CLAUDE.md` coding guidelines | `vibe`, `spec`, `review` checks | No duplication in `Project/CLAUDE.md` |
| `Project/CLAUDE.md` session docs (handover, ADR) | Dropped | Not used by any v3 rule |
| `Project/.agent-local/local-tools.md` | `Project/.agent-local/` | Unchanged |
| `Project/.claude/rules/local-tools.md` | Dropped | Duplicate of the `.agent-local` copy |
| `Prompts/chat-prompt-*.md` | Dropped | Persona prompts. Start a task with `/spec` or `/vibe` |

## Tests

```text
python Global/.claude/skills/steering-write/scripts/validate_frontmatter.py --all tests/valid
python Global/.claude/skills/steering-write/scripts/validate_frontmatter.py --all tests/invalid
python Global/.claude/skills/memory-tidy/scripts/archive_done.py --self-test
```

Hook dry-run: run `pwsh -NoProfile -File tests/hooks-dryrun.ps1`. It builds a throwaway project in `%TEMP%`, runs allow and block cases for each hook, removes the project, and exits 0 if all cases pass. Add `-Hooks $HOME/.claude/hooks` to test the installed copies.

The validator: the valid set exits 0. The invalid set exits 1. It reports wrong field order, unquoted values, bad tags, an invalid date, a missing blank line, pair drift, a missing counterpart, and a duplicate `id`.
