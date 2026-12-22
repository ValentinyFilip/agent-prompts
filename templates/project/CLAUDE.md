# <Project Name>

<What the application does, who uses it, and which systems it talks to. Two or three sentences.>

## Commands

- Build: `<command>`
- Test: `<command>`. One test: `<command with a filter>`
- Run: `<command>`. It listens on `<URL>`.
- Lint and types: `<command>`
- All checks: `scripts/check.ps1`

## Map

<Only the folders whose name does not tell what is in them.>

- `<path>`: <what it holds, what depends on it>

## Rules of This Project

<What a new developer gets wrong here. Each rule has its reason.>

- <For example: do not run the API locally against the shared database, because it applies migrations at startup.>

## Versions and Branches

- <Where the version is, when to bump it, how to tag a release.>
- <Branch name pattern, with one example.>

## Working Rules

- Ask if the answer changes the result or if a wrong choice is hard to undo. Otherwise select the sensible default and name it.
- If the request has a simpler solution, say so before you build the complex one.
- Make the smallest change that fully solves the request. No feature, abstraction, or option that nobody asked for.
- Touch only the lines that the request needs, and match the style of the file. Remove what your change made unused. Report other dead code, do not delete it.
- For a bug, write a test that reproduces it first.
- Before you say that the work is done, run the commands above for the changed part. Name what you did not verify.

## More

- `.steering/`: product, tech, and structure in detail.
- <Other documents that an agent needs, one line each.>
