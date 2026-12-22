---
name: review-security
description: Use for a security review of a pull request, branch, diff, or file - authorization, injection, secrets, sensitive data, unsafe input. Use when the user asks for a security review, or when a change touches authentication, user input, SQL, files, secrets, or a public endpoint.
---

# Security Review

Target: `$ARGUMENTS`. Resolve it with `../review/references/common.md` (section Target).

## Where to Run

- If this session wrote or changed the code under review, run the review in the `security-reviewer` agent, because your own context would bias the review. Give the agent only the target refs and the PR link, not your view of the change.
- Otherwise, for example a pull request of another developer in a new chat, do the review here. The context is already clean, and an agent only adds cost.
- If the user also asked for a normal review, follow section Both Reviews in `../review/references/common.md`.
- In Antigravity the agent cannot run commands. Give it the `git diff` output and the paths of the new files.

## Steps

1. Get the diff and read each changed file at the head ref.
2. For each change, find where untrusted data enters: HTTP request, message, file, external API, data from another system. Find where the data goes: database, file system, shell, HTML, outgoing HTTP call, log.
3. Read the full path from the entry to the sink. Read also the unchanged lines on this path, because the change can open a defect in code that it does not touch.
4. If `REVIEW.md` exists in the repository root, read it. It can name the security checks that CI already does.
5. Check each item:
   - Authorization: each new or changed endpoint has an authorization policy. `AllowAnonymous` has a reason. Access to a record checks the owner or the tenant. Role and policy checks are not weaker than before.
   - Authentication: tokens are validated (signature, issuer, audience, lifetime). No custom token parsing.
   - Injection: no SQL built from strings (`FromSqlRaw`, `ExecuteSqlRaw`, Dapper, `SqlCommand`). No input in `Process.Start` arguments. No input in file paths without a check against path traversal. No unencoded input in HTML (`Html.Raw`, `MarkupString`, `innerHTML`, `dangerouslySetInnerHTML`).
   - Deserialization: no `BinaryFormatter`, no `TypeNameHandling` other than `None`, no type name from input.
   - Outgoing calls: a URL or host from input has an allow list.
   - Secrets: no key, password, token, or connection string in code, in committed config, in logs, or in exception messages.
   - Sensitive data: no personal data or tokens in logs and traces. Error responses contain no stack trace or internal detail.
   - Crypto: no MD5 or SHA1 for passwords. Tokens come from `RandomNumberGenerator`, not `Random`. Certificate validation is not turned off.
   - Input limits: size limits on request bodies, uploads (type, size, name), and collections. No regex from input, and no regex without a timeout on input. No query without paging on user-sized data.
   - Mass assignment: no request bound directly to an entity.
   - Web: no CORS with any origin and credentials. Cookies have `Secure`, `HttpOnly`, and `SameSite`. Cookie authentication has CSRF protection.
   - Dependencies: flag a new package or a version change for a vulnerability check, unless `REVIEW.md` says that CI does it.
6. Report only findings with a concrete attack: who sends what, and what happens. No general advice and no nits.
7. If the same defect occurs in more places, report it once and list each place.
8. Do not edit files. The user or the calling playbook decides what to fix.

## Output

```text
path:line: blocker|warn: problem. attack: <who sends what -> result>. fix.
```

Or `No findings.` Order: blockers first.

## Definition of Done

- [ ] Each changed entry point traced to its sinks, unchanged lines included.
- [ ] Every finding has `path:line`, severity, problem, attack, and fix.
- [ ] No file edited.
