---
name: release
description: Use to release a version - decide patch, minor, or major, bump the project version, and create and push the release tag after the merge. Use when the user says release, bump the version, tag, or "vydat verzi".
---

# Release

## Steps

1. Find the convention of the repository:
   - the version file: `<Version>` in `*.csproj`, `version` in `package.json`, `version:` in `pubspec.yaml`,
   - the tag pattern and type: `git tag --sort=-creatordate | head -5`, then `git cat-file -t <last tag>` (`tag` = annotated, `commit` = lightweight),
   - when the bump happens: if the version file is ahead of the last tag on main, the bump goes in the feature branch.
   If `.steering/` describes the release, obey it.
2. Select the bump and show it in one line with the reason:
   - patch: a fix, no new behavior,
   - minor: a new feature, endpoint, or field that old clients can ignore,
   - major: a removed or changed contract, or a database change that old clients cannot use.
   If you are not sure, ask the user.
3. Bump the version file in the feature branch. Follow the history: in the change commit, or in its own commit.
4. Stop. Tag only after the merge. Ask the user if the merge request is merged.
5. After the merge: run `git fetch`, then make sure that the main branch has the bumped version. Create the tag on that merge commit, with the pattern and type from step 1.
6. Show the tag and its commit. Push the tag only after the user approves.
7. Report the version, the tag, and the commit.

## Hard Rules

- Never tag a feature branch or an unmerged commit.
- Never move, delete, or re-push an existing tag.
- Never push without approval.
- If the version file is lower than the last tag, or two tags point to one commit, stop and ask.

## Definition of Done

- [ ] Bump type stated with its reason.
- [ ] Version file changed in the feature branch.
- [ ] Tag created on the merge commit with the repository pattern, pushed after approval.
