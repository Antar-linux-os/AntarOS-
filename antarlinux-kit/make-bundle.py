#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
يبني ملفاً نصياً واحداً (antarlinux-kit.txt) يعيد إنشاء المجموعة كاملة.
المصدر هو الملفات نفسها، فالملف المجمّع لا يختلف عنها أبداً.
التشغيل:  python3 make-bundle.py
"""
import os, base64, sys

KIT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(KIT, "antarlinux-kit.txt")
SKIP = {"antarlinux-kit.txt"}
TEXT_EXT = {".sh", ".list", ".txt", ".xml", ".conf", ".desktop", ".svg", ".md"}

def files():
    for root, dirs, names in os.walk(KIT):
        dirs[:] = sorted(d for d in dirs if d not in {".git", "out", "work", "scripts", "__pycache__"})
        for n in sorted(names):
            p = os.path.join(root, n)
            rel = os.path.relpath(p, KIT)
            if rel in SKIP or rel.endswith(".pyc"):
                continue
            yield rel, p

def is_text(path):
    if os.path.splitext(path)[1].lower() in TEXT_EXT:
        try:
            open(path, encoding="utf-8").read()
            return True
        except UnicodeDecodeError:
            return False
    return False

def main():
    items = list(files())
    # The checked-in source bundle is the sole root-level project payload.
    # Refuse generation when the unpacked source set is incomplete instead of
    # silently rewriting the bundle as a tiny, incomplete kit.
    required = [
        "build.sh", "genapkovl-antar.sh", "genapkovl-antarpro.sh",
        "mkimg.antar.sh", "mkimg.antarpro.sh", "overlay/usr/local/bin/antar-installer",
        "overlay/usr/local/bin/antar-store", "overlay/usr/local/bin/antar-preflight",
        "overlay-pro/usr/local/bin/antarpro-installer", "packages/installer.list",
        "packages/milestone1.list", ".github/workflows/build.yml",
    ]
    present = {rel for rel, _ in items}
    missing = [rel for rel in required if rel not in present]
    if missing:
        raise SystemExit("Refusing to generate incomplete bundle; missing: " + ", ".join(missing))
    if len(items) < 60:
        raise SystemExit(f"Refusing to generate suspiciously small bundle ({len(items)} source files)")
    out = []
    out.append("#!/bin/sh\n")
    out.append("""# ============================================================
#  AntarLinuxOS - ملف واحد يعيد إنشاء مجموعة البناء كاملة
#
#  احفظ هذا الملف باسم  antarlinux-kit.txt  ثم شغّله:
#      sh antarlinux-kit.txt
#  فيُنشئ مجلد  antarlinux-kit  بكل ملفاته، ثم اتبعه بقراءة
#  README.ar.txt الذي في داخله.
#
#  الملف نصّي بالكامل: الملفات النصية كما هي، والصور مُرمّزة
#  بـ base64. لا يحتاج إنترنت ولا أي برنامج إضافي.
# ============================================================
set -e

mkdir -p antarlinux-kit
cd antarlinux-kit
""")
    for i, (rel, path) in enumerate(items, 1):
        d = os.path.dirname(rel)
        out.append("\nmkdir -p '%s'\n" % (d if d else "."))
        # A symlink is part of the source set: keep the link itself rather than
        # following it, so the rebuilt kit is the kit that was bundled.
        if os.path.islink(path):
            out.append("ln -sf '%s' '%s'\n" % (os.readlink(path), rel))
            continue
        if is_text(path):
            data = open(path, encoding="utf-8").read()
            delim = "ANTAR_EOF_%d" % i
            assert delim not in data, "delimiter collision in " + rel
            if not data.endswith("\n"):
                data += "\n"
            out.append("cat > '%s' <<'%s'\n%s%s\n" % (rel, delim, data, delim))
        else:
            b = open(path, "rb").read()
            delim = "ANTAR_B64_%d" % i
            enc = base64.b64encode(b).decode("ascii")
            enc = "\n".join(enc[j:j+76] for j in range(0, len(enc), 76))
            out.append("base64 -d > '%s' <<'%s'\n%s\n%s\n" % (rel, delim, enc, delim))
    # Empty directories are part of the source set too, and a file list alone
    # would drop them.
    for root, dirs, names in os.walk(KIT):
        dirs[:] = sorted(d for d in dirs if d not in {".git", "out", "work", "scripts", "__pycache__"})
        if not dirs and not names and root != KIT:
            out.append("mkdir -p '%s'\n" % os.path.relpath(root, KIT))
    # The executable bits come from the tree, not from a list kept here. The list that
    # used to live on this line missed six files that git records as executable -
    # etc/init.d/lxdm among them - so a kit unpacked from this file produced a live
    # image whose display manager was mode 644, and OpenRC skipped it without a word.
    # A hand-kept list of modes is the same defect as a hand-kept list of settings.
    execs = [rel for rel, path in items
             if not os.path.islink(path) and os.stat(path).st_mode & 0o111]
    out.append("\nchmod +x %s 2>/dev/null || true\n"
               % " ".join("'%s'" % e for e in execs))
    out.append("""# Set source-kit executable bits once; the command above includes all live tools.

printf '\\nتم إنشاء المجموعة في مجلد antarlinux-kit\\n'
printf 'اقرأ الآن:  antarlinux-kit/README.ar.txt\\n\\n'
""")
    txt = "".join(out)
    open(OUT, "w", encoding="utf-8").write(txt)
    print("wrote %s: %d files, %.1f KB" % (OUT, len(items), len(txt.encode()) / 1024.0))

if __name__ == "__main__":
    main()
