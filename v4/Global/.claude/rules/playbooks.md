# Playbooks

A playbook is a skill that contains the procedure for one type of task. Playbooks are the default way to work.

## How They Work

- The always-loaded files contain only the rules that apply to every task. The procedure for a task is in a playbook.
- Before you invoke a skill, you see only its `description`. The `description` tells when to use the skill.
- The skill body loads when you invoke the skill. Its `references/` and scripts load only when a step needs them.
- Hooks, deny rules, and CI enforce the rules that must always apply. Subagents are only for context isolation.

## What to Do

1. Before you start a task, select the playbook that matches it and invoke it. A question or a read-only analysis needs no playbook.
2. Follow the playbook and complete its Definition of Done. If a step does not apply to the task, skip it and say so in one line.
3. If no playbook matches, tell the user in one line. Then work by the rules in `CLAUDE.md`.
4. If the task changes, select the playbook again.
5. If a hook or a deny rule blocks a call, do not go around it. Do what the message tells you, or ask the user.
6. If a playbook gives a wrong result, tell the user. Do not change the playbook without approval.
7. If the user corrects how you work, propose the change to the playbook (skill file) that caused it. Do not save the correction to Claude Code memory: memory applies on one machine only, and the next session follows the playbook again.
