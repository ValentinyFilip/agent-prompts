# Review Target and Merge

The `review` and `review-security` skills use this file.

## Target

Resolve the target to a base ref and a head ref before the review.

| Input | Base ref | Head ref |
|-------|----------|----------|
| GitHub PR number or URL | `origin/<base>`, base from `gh pr view <n> --json baseRefName -q .baseRefName` | `git fetch origin pull/<n>/head:refs/review/pr-<n>`, then `refs/review/pr-<n>` |
| GitLab MR number or URL | `origin/<target>`, target branch from the GitLab MCP server, else the default branch | `git fetch origin merge-requests/<n>/head:refs/review/mr-<n>`, then `refs/review/mr-<n>` |
| Branch name | `origin/master` or `origin/main`, the default branch | the branch |
| Empty | `HEAD` | the working tree |

1. If the PR is in a different repository than the current folder, ask the user for the local path.
2. Run `git fetch origin <base>` so that the base ref is current.
3. Get the diff: `git diff <base>...<head>`. For an empty target: `git diff HEAD`, and `git ls-files --others --exclude-standard` for the new files. `git diff` does not show new files, so read each one in full.
4. Read a changed file at the head ref with `git show <head>:<path>`. Do not check out the PR branch, because that changes the working tree of the user.
5. For a PR, read the title and the description (`gh pr view <n>`, or the GitLab MCP server). They tell what the change must do.

## Both Reviews

If the user asks for a review and a security review together:

1. If this session wrote the code, start the `reviewer` and `security-reviewer` agents in one message, so that they run in parallel.
2. Otherwise, do the two reviews here, one after the other.
3. Merge the findings into one list. Blockers first.
4. Put `[review]` or `[security]` before each finding. If both reviews report the same line and problem, keep one finding with both tags.
