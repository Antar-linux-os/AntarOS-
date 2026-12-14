#!/usr/bin/env python3
"""Does the kit still say what the repository says?

`antarlinux-kit.txt` is the kit as one file: every file under this directory, the text
ones as they are and the rest as base64 blobs. It is how the kit is distributed and
what the README tells a person to run, so it is a real artefact and not a cache.

On 12 December it disagreed with the repository in five files, and three of them were
fixes made the same afternoon: the live sudoers was the wide policy in the kit and the
narrowed one in the repository, the session entry had no weak-mode question, no
timezone and no locale, and the store had no installed index, which is the twenty
second wait between the click and the window.

The overlay directory and ci/ are the only source. This script is the comparison: it
exits non-zero when they have drifted, so the kit can be generated output that is
checked rather than a second place work goes to be forgotten.

The first version of this script compared only the base64 blobs, and the text entries
went unchecked: on 12 December the kit still carried `SAKHR_REF=2292dc8` while the
repository pinned 90001cc, so the file a person downloads would have built an image
from the tree that predates the store - the exact failure the blobs were being checked
for, in the half of the file nobody compared. Every entry is compared now.
"""
import base64
import os
import re
import sys

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TXT = os.path.join(KIT, 'antarlinux-kit.txt')
BLOB = re.compile(r"^base64 -d > '([^']+)' <<'(ANTAR_B64_[0-9]+)'\s*$")
CHMOD = re.compile(r"^chmod \+x (.*?)\s*(2>|$)", re.M)
TEXT = re.compile(r"^cat > '([^']+)' <<'(ANTAR_EOF_[0-9]+)'\s*$")
LINK = re.compile(r"^ln -sf '([^']*)' '([^']+)'\s*$")


def entries():
    """Every file the kit writes: (path, bytes or None, error or None, link target, kind)."""
    lines = open(TXT, encoding='utf-8', errors='replace').read().split('\n')
    i = 0
    while i < len(lines):
        line = lines[i]
        m = BLOB.match(line)
        if m:
            path, delim = m.group(1), m.group(2)
            i += 1
            data = []
            while i < len(lines) and not lines[i].startswith(delim):
                data.append(lines[i])
                i += 1
            try:
                yield path, base64.b64decode(''.join(data)), None, None, 'blob'
            except Exception as exc:                 # noqa: BLE001 - reported, not raised
                yield path, None, str(exc), None, 'blob'
            i += 1
            continue
        m = TEXT.match(line)
        if m:
            path, delim = m.group(1), m.group(2)
            i += 1
            data = []
            while i < len(lines) and lines[i] != delim:
                data.append(lines[i])
                i += 1
            # The file's own bytes sit between the header and the delimiter, so what
            # is read back joined with newlines is the file, and the newline that
            # ended its last line is the one the split took away.
            body = '\n'.join(data) + '\n' if data else ''
            yield path, body.encode('utf-8'), None, None, 'text'
            i += 1
            continue
        m = LINK.match(line)
        if m:
            yield m.group(2), None, None, m.group(1), 'link'
        i += 1


def _mode_differences(kit, txt):
    """The executable bit, which the kit records on one chmod line.

    A file the tree marks executable and the kit does not is a live image whose init
    script OpenRC skips in silence - exactly what happened to /etc/init.d/lxdm, on the
    artefact people are told to run.
    """
    listed = set()
    for line in open(txt, encoding='utf-8', errors='replace').read().split('\n'):
        if line.startswith('chmod +x '):
            for word in line[len('chmod +x '):].split():
                listed.add(word.strip("'"))
    out = []
    for rel, path in _tree_files(kit):
        if os.path.islink(path):
            continue
        want = bool(os.stat(path).st_mode & 0o111)
        have = rel in listed
        if want != have:
            out.append((rel, 'is executable in the repository and not in the kit'
                        if want else
                        'is not executable in the repository and marked executable in the kit'))
    return out


def _tree_files(kit):
    for root, dirs, names in os.walk(kit):
        dirs[:] = sorted(d for d in dirs if d not in {'.git', 'out', 'work', 'scripts', '__pycache__'})
        for n in sorted(names):
            p = os.path.join(root, n)
            rel = os.path.relpath(p, kit)
            if rel in ('antarlinux-kit.txt',) or rel.endswith('.pyc'):
                continue
            yield rel, p


def main():
    if not os.path.exists(TXT):
        print('no %s' % TXT)
        return 2
    total = same = 0
    differ = []
    missing = []
    kinds = {'text': 0, 'blob': 0, 'link': 0}
    for path, decoded, err, link, kind in entries():
        kinds[kind] = kinds.get(kind, 0) + 1
        total += 1
        if err:
            differ.append((path, 'does not decode: %s' % err))
            continue
        full = os.path.join(KIT, path)
        if not os.path.exists(full) and not os.path.islink(full):
            missing.append(path)
            continue
        if link is not None:
            if os.path.islink(full) and os.readlink(full) == link:
                same += 1
            else:
                differ.append((path, 'is not a link to %s' % link))
            continue
        if os.path.islink(full):
            differ.append((path, 'is a link in the repository and a file in the kit'))
            continue
        with open(full, 'rb') as fh:
            real = fh.read()
            # The kit gives every text file a final newline; a file in the repository
            # that lacks one is the same file, not drift.
            if real == decoded or real + b'\n' == decoded:
                same += 1
            else:
                differ.append((path, 'differs from the repository'))
    differ.extend(_mode_differences(KIT, TXT))
    # The root copy is the file a person downloads and runs; the copy inside the kit
    # directory is the one this script used to compare, and it is not the one that
    # ships. On 14 December the root copy was 54 entries behind - no antar-lxdm, no
    # antar-store-launch, no overlay-home at all - and every green tick said the kit
    # was clean, because nobody opened the file a person actually runs.
    root = os.path.join(os.path.dirname(KIT), 'antarlinux-kit.txt')
    if not os.path.exists(root):
        missing.append('antarlinux-kit.txt (repository root)')
        print('root copy is missing: %s' % root)
    else:
        with open(root, 'rb') as fh:
            root_bytes = fh.read()
        with open(TXT, 'rb') as fh:
            kit_bytes = fh.read()
        if root_bytes == kit_bytes:
            print('root copy: identical to the kit copy')
        else:
            differ.append(('antarlinux-kit.txt (repository root)',
                           'differs from the kit copy; copy it back with '
                           'cp antarlinux-kit/antarlinux-kit.txt antarlinux-kit.txt'))
            print('root copy: DIFFERS from the kit copy')
    print('kit entries=%d identical=%d differ=%d missing=%d' % (total, same, len(differ), len(missing)))
    # What this compared, and what it did not. A checker that only says "no drift" is a
    # clean result that cannot be told apart from a blind spot: this one compared the
    # base64 blobs alone for an afternoon and reported the text half clean while eleven
    # text files were stale. So it says its own scope out loud.
    print('  compared: %d text files, %d base64 blobs, %d symlinks, and the executable bit '
          'of every entry' % (kinds['text'], kinds['blob'], kinds['link']))
    print('  not compared: ownership, empty directories, and timestamps')
    for path in missing:
        print('  MISSING %s' % path)
    for path, why in differ:
        print('  DIFFERS %s (%s)' % (path, why))
    if differ or missing:
        print()
        print('The overlay directory and ci/ are the source. Regenerate the kit from them;')
        print('do not edit the blobs by hand, because the next drift will be somewhere nobody looks.')
        return 1
    print('no drift')
    return 0


if __name__ == '__main__':
    sys.exit(main())
