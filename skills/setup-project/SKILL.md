---
name: setup-project
description: Use to set up a repository for the playbooks, or to update an old setup - create or migrate its CLAUDE.md, and create .agent-local, .steering, .specs, and the other project files from the plugin templates. Use when the user says setup project, or when a repository has no CLAUDE.md or a CLAUDE.md that names removed rules.
---

# Setup Project

Templates: `${CLAUDE_PLUGIN_ROOT}/templates/project/`. Work in the current checkout. Do not switch the branch and do not commit.

## Steps

1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/setup_project.ps1" -Project <repository root>`. It creates only what is missing and never overwrites a file:
   - folders `.agent-local/`, `.steering/`, `.specs/`,
   - `.agent-local/activeContext.md`, `.agent-local/sessionProgress.md`, and `.agent-local/local-tools.md` (only if the repository has a .NET solution),
   - `/.agent-local/` in `.gitignore`, if git does not ignore it yet,
   - `CLAUDE.md` from the template, if there is none.
2. Collect the facts for `CLAUDE.md`:
   - commands: solution, CI files, `package.json`, `README.md`. Write only commands that you found or ran.
   - rules of the project: `.steering/`, `AGENTS.md`, `docs/`, and the old `CLAUDE.md`. Look for prohibitions, database and environment traps, and generated code. This section has the most value, because nobody can read it from the code.
   - versions and branches: the last tags and the branch names.
   Ask the user in one message for traps that you did not find.
3. Fill in the template sections. Delete a line or a section if there is no fact for it, and never leave a `<placeholder>`. Do not repeat what the code, a global rule, or a linked document says. Aim for less than 80 lines.
4. If `CLAUDE.md` existed, edit it into this structure:
   - Keep each project-specific rule word for word (versioning, branches, hotfix) and each import of a project document.
   - Replace the old general guidelines ("Think Before Coding", "Simplicity First", "Surgical Changes", "Goal-Driven Execution") with the section Working Rules. It says the same in five lines, and colleagues without the plugin still have it.
   - Delete sections that name removed rules or skills (`/steering-manager`, `~/.claude/rules/language-style.md`, `~/.claude/rules/steering-contract.md`, `sdd-tdd-engine`, dual-file compression, delegation to plugin agents), and copies of the global rules (mode announcement, precedence, self-check).
   - If the file only points to `AGENTS.md`, leave it and propose the missing facts for `AGENTS.md`.
5. The other templates. Run the script again with `-With "<file>,<file>"` or `-With all`. Then fill in the text in `<>` from the facts of step 2.
   - New project (no application code yet): copy all of them without a question. For a project that is not .NET, leave out `.editorconfig` and `Directory.Build.props`.
   - Existing project: list the missing files in one question with the effect of each one, and copy only what the user selects.

   | File | Effect |
   |---|---|
   | `scripts/check.ps1` | The Stop hook runs it after each task. It must pass and take less than about two minutes. Run it once before you finish |
   | `.claude/skills/verify/SKILL.md` | Tells how to start and try the application |
   | `REVIEW.md` | The `review` skill reads it. Ask the user for the blockers |
   | `.claude/settings.json` | Deny rules for the whole team. If the file exists, merge the rules by hand |
   | `.editorconfig` | Code style that the build enforces. In an existing project, it can fail the build |
   | `Directory.Build.props` | Nullable, implicit usings, and code style in the build. In an existing project, it can fail the build |

   After you copy one of the last two to an existing project, run the build. If it fails, show the errors and ask the user to keep or remove the file. If a file still has `<>` text that nobody can fill in, delete it.
6. If `.steering/` has no documents, offer to write `product`, `tech`, and `structure` with the `steering-write` skill. Do not write them here: they need the approval marker.
7. Register the project in `~/.claude/rules/projects.md`, which loads in every session. One line for each entry, sorted by code:

   ```markdown
   # Projects

   Code, path, purpose. A task or a ticket names a project by its code.

   - HSTD.324.HIS: `C:/data/projects/HSTD-324/hewa/src/HSTD.HIS` - <purpose in a few words>
   ```

   - Always ask the user for the codes, also if you have a good guess. The pattern is `<customer>.<number>`, with `.<application>` if one repository holds more applications. Propose the entries from the folder name and the applications in the repository.
   - One repository can have more entries. Each entry has the most exact path of its application.
   - If a code exists, correct its path. Do not add it a second time.
8. Show `git status`, the diff of `CLAUDE.md`, and the new lines of `projects.md`.

## Definition of Done

- [ ] No file overwritten, no project-specific rule lost.
- [ ] No `<placeholder>` in a created file, no reference to a missing file in `CLAUDE.md`.
- [ ] Codes confirmed by the user, no code two times in `projects.md`.
- [ ] Nothing committed, branch not changed.
