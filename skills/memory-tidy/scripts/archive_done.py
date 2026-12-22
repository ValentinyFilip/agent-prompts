"""Move done items (`- [x]` and their indented sub-lines) from sessionProgress.md to an archive file.

Usage: python archive_done.py <sessionProgress.md> <archive.md>
       python archive_done.py --self-test
The archive gets the heading of each moved item. A heading left with no content is removed.
Nothing is deleted: each moved line is in the archive.
"""
import os
import re
import sys

DONE = re.compile(r'^(\s*)- \[[xX]\]')
HEADING = re.compile(r'^#{1,6} ')


def split(lines):
    keep, moved, count, heading, heading_sent = [], [], 0, None, False
    i = 0
    while i < len(lines):
        line = lines[i]
        if HEADING.match(line):
            heading, heading_sent = line, False
        m = DONE.match(line)
        if not m:
            keep.append(line)
            i += 1
            continue
        indent = len(m.group(1))
        block = [line]
        i += 1
        while i < len(lines) and lines[i].strip() and len(lines[i]) - len(lines[i].lstrip()) > indent:
            block.append(lines[i])
            i += 1
        if heading and not heading_sent:
            moved += ['', heading]
            heading_sent = True
        moved += block
        count += 1
    return drop_empty_headings(keep), moved, count


def drop_empty_headings(lines):
    out = []
    for i, line in enumerate(lines):
        if HEADING.match(line):
            rest = lines[i + 1:]
            nxt = next((j for j, l in enumerate(rest) if HEADING.match(l)), len(rest))
            level = len(line) - len(line.lstrip('#'))
            sub = nxt < len(rest) and len(rest[nxt]) - len(rest[nxt].lstrip('#')) > level
            if not any(l.strip() for l in rest[:nxt]) and not sub:
                continue
        out.append(line)
    # Collapse runs of blank lines that the removal left.
    return [l for i, l in enumerate(out) if l.strip() or i == 0 or out[i - 1].strip()]


def main(src, dst):
    raw = open(src, encoding='utf-8', newline='').read()
    eol = '\r\n' if '\r\n' in raw else '\n'
    keep, moved, count = split(raw.splitlines())
    if not count:
        print('moved 0 items')
        return
    os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
    with open(dst, 'a', encoding='utf-8', newline='') as f:
        f.write(eol.join(moved) + eol)
    with open(src, 'w', encoding='utf-8', newline='') as f:
        f.write(eol.join(keep) + eol)
    print(f'moved {count} items ({len(moved)} lines) to {dst}; {src} now {len(keep)} lines')


def self_test():
    sample = ['# P', '', '## A', '- [x] a1', '  - note a1', '- [ ] a2', '', '## B', '- [x] b1', '', '## C', 'text']
    keep, moved, count = split(sample)
    assert count == 2, count
    assert keep == ['# P', '', '## A', '- [ ] a2', '', '## C', 'text'], keep
    assert moved == ['', '## A', '- [x] a1', '  - note a1', '', '## B', '- [x] b1'], moved
    print('self-test passed')


if __name__ == '__main__':
    if sys.argv[1:] == ['--self-test']:
        self_test()
    elif len(sys.argv) == 3:
        main(sys.argv[1], sys.argv[2])
    else:
        sys.exit(__doc__)
