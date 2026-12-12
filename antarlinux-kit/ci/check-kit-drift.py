#!/usr/bin/env python3
"""Does the kit still say what the repository says?

`antarlinux-kit.txt` is the kit as one file: 122 base64 blobs that unpack into the
overlay directory and ci/. It is how the kit is distributed and what the README tells
a person to run, so it is a real artefact and not a cache.

On 12 December it disagreed with the repository in five files, and three of them were
fixes made the same afternoon: the live sudoers was the wide policy in the kit and the
narrowed one in the repository, the session entry had no weak-mode question, no
timezone and no locale, and the store had no installed index, which is the twenty
second wait between the click and the window.

The overlay directory and ci/ are the only source. This script is the comparison: it
exits non-zero when they have drifted, so the kit can be generated output that is
checked rather than a second place work goes to be forgotten.
"""
import base64
import os
import re
import sys

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TXT = os.path.join(KIT, 'antarlinux-kit.txt')
START = re.compile(r"^base64 -d > '([^']+)' <<'ANTAR_B64_[0-9]+'\s*$")


def blobs():
    lines = open(TXT, encoding='utf-8', errors='replace').read().split('\n')
    i = 0
    while i < len(lines):
        m = START.match(lines[i])
        if not m:
            i += 1
            continue
        path = m.group(1)
        i += 1
        data = []
        while i < len(lines) and not lines[i].startswith('ANTAR_B64_'):
            data.append(lines[i])
            i += 1
        try:
            yield path, base64.b64decode(''.join(data)), None
        except Exception as exc:                     # noqa: BLE001 - reported, not raised
            yield path, None, str(exc)
        i += 1


def main():
    if not os.path.exists(TXT):
        print('no %s' % TXT)
        return 2
    total = same = 0
    differ = []
    missing = []
    for path, decoded, err in blobs():
        total += 1
        if err:
            differ.append((path, 'does not decode: %s' % err))
            continue
        full = os.path.join(KIT, path)
        if not os.path.exists(full):
            missing.append(path)
            continue
        with open(full, 'rb') as fh:
            if fh.read() == decoded:
                same += 1
            else:
                differ.append((path, 'differs from the repository'))
    print('kit blobs=%d identical=%d differ=%d missing=%d' % (total, same, len(differ), len(missing)))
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
