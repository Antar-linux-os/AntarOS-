#!/usr/bin/env python3
"""Keep the frame that actually has a picture in it.

The greeter window exists before it paints, so a screendump taken the moment the
probe finds the window comes back black. Take several and keep the brightest.
"""
import sys
from pathlib import Path


def bright(path):
    try:
        data = Path(path).read_bytes()
        header = data.split(b"\n", 3)
        w, h = map(int, header[1].split())
        rgb = header[3]
        if header[0] != b"P6" or len(rgb) != w * h * 3:
            return 0
    except Exception:
        return 0
    return sum(max(c) > 60 for c in zip(rgb[::3], rgb[1::3], rgb[2::3]))


def main():
    if len(sys.argv) < 3:
        raise SystemExit("usage: pick-frame.py DEST FRAME...")
    dest, frames = sys.argv[1], sys.argv[2:]
    scored = sorted(((bright(f), f) for f in frames), reverse=True)
    best, name = scored[0]
    if best == 0:
        print(f"pick-frame: every frame is black, kept {name}")
        return 1
    Path(dest).write_bytes(Path(name).read_bytes())
    print(f"pick-frame: kept {name} with {best} bright pixels")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
