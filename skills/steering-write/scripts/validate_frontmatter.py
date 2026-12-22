#!/usr/bin/env python3
"""Validate the six-field frontmatter of .steering/ and .specs/ Markdown files.

Usage:
  validate_frontmatter.py FILE [FILE ...]   check files; a dual-file sibling is checked for parity
  validate_frontmatter.py --all ROOT        check every .md under ROOT/.steering and ROOT/.specs,
                                            unique ids, and (dual-file mode) pair completeness
Exit code: 0 = all OK, 1 = at least one FAIL, 2 = usage error.
"""
import datetime
import re
import sys
from pathlib import Path

KEBAB = r"[a-z0-9]+(?:-[a-z0-9]+)*"
FIELDS = [
    ("id", re.compile(rf'^id: "({KEBAB})"$')),
    ("title", re.compile(r'^title: "([^"]+)"$')),
    ("description", re.compile(r'^description: "([^"]+)"$')),
    ("applies_to", re.compile(r'^applies_to: "([^"]+)"$')),
    ("tags", re.compile(r"^tags: \[(.+)\]$")),
    ("last_updated", re.compile(r'^last_updated: "(\d{4}-\d{2}-\d{2})"$')),
]
TAG = re.compile(rf'^"({KEBAB})"$')


def read_lines(path):
    return path.read_text(encoding="utf-8-sig").splitlines()


def check_file(path):
    """Return (errors, frontmatter_lines, id)."""
    try:
        lines = read_lines(path)
    except (OSError, UnicodeDecodeError) as exc:
        return [f"cannot read: {exc}"], None, None
    if len(lines) < 9 or lines[0] != "---":
        return ["file must start with '---' and the six-field frontmatter"], None, None
    errors, doc_id = [], None
    for i, (name, rx) in enumerate(FIELDS, start=1):
        m = rx.match(lines[i])
        if not m:
            got = lines[i].split(":", 1)[0]
            if got == name:
                errors.append(f"line {i + 1}: '{name}' value not quoted or wrong format")
            else:
                errors.append(f"line {i + 1}: expected field '{name}', got '{got}' (order is fixed)")
            continue
        if name == "id":
            doc_id = m.group(1)
        elif name == "tags":
            tags = [t.strip() for t in m.group(1).split(",")]
            bad = [t for t in tags if not TAG.match(t)]
            if bad:
                errors.append(f"tags: not quoted lowercase kebab-case: {', '.join(bad)}")
            if len(set(tags)) != len(tags):
                errors.append("tags: duplicates")
        elif name == "last_updated":
            try:
                datetime.date.fromisoformat(m.group(1))
            except ValueError:
                errors.append(f"last_updated: not a real date: {m.group(1)}")
    if lines[7] != "---":
        errors.append("line 8: expected closing '---' (exactly six fields)")
    elif lines[8] != "":
        errors.append("line 9: expected one blank line after frontmatter")
    return errors, lines[:8], doc_id


def sibling(path):
    name = path.name
    if name.endswith(".original.md"):
        return path.with_name(name[: -len(".original.md")] + ".md")
    return path.with_name(name[: -len(".md")] + ".original.md")


def validate(paths, require_pairs=False):
    failed, seen_ids, done = False, {}, set()
    for path in paths:
        if path in done:
            continue
        group = [path]
        sib = sibling(path)
        if sib.exists():
            group.append(sib)
        elif require_pairs:
            print(f"FAIL {path}: dual-file mode, missing counterpart {sib.name}")
            failed = True
        results = {}
        for p in group:
            done.add(p)
            errors, fm, doc_id = check_file(p)
            results[p] = fm
            if doc_id and not p.name.endswith(".original.md"):
                seen_ids.setdefault(doc_id, []).append(p)
            if errors:
                failed = True
                for e in errors:
                    print(f"FAIL {p}: {e}")
            else:
                print(f"OK   {p}")
        if len(group) == 2 and all(results.values()) and results[group[0]] != results[group[1]]:
            print(f"FAIL {path}: frontmatter differs from {group[1].name}")
            failed = True
    for doc_id, owners in seen_ids.items():
        if len(owners) > 1:
            print(f"FAIL id '{doc_id}' used by: {', '.join(map(str, owners))}")
            failed = True
    return failed


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    if argv[0] == "--all":
        if len(argv) != 2:
            print(__doc__)
            return 2
        root = Path(argv[1])
        paths = sorted(p for d in (".steering", ".specs") for p in (root / d).rglob("*.md"))
        if not paths:
            print(f"OK   no .steering/ or .specs/ Markdown under {root}")
            return 0
        dual = (root / ".steering" / ".dual-file").exists()
        return 1 if validate(paths, require_pairs=dual) else 0
    return 1 if validate([Path(a) for a in argv]) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
