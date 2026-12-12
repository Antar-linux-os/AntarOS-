# Release decisions for the Home edition

Decisions taken about what may and may not ship, with the reason beside them. A
decision written here is not a task; it is the answer to a question that will come
back.

## The start menu's two unfinished rows (12 December)

«الأدوات» comes out of the release. The row is `Glyph::Hash` in the start menu and
pressing it shows «قائمة الأدوات لسه مش متبنية»: its entire function is to explain
that it does nothing. The start menu is the first thing a person opens, and it
should not open onto an apology.

«الملفات الحديثة» stays only if it is built before the release: the files opened
recently, in order, with the program that opened them. If it is not built by then
it comes out with «الأدوات». The reason it is not simply dropped now is that
recent files is one of the few items in that menu that is a Windows 10 signature,
and the whole requirement for this edition is that someone arriving from Windows
recognises where they are.

Both rows stay as they are in the release candidate: an RC that says what it does
not have is more useful to us than a clean one.

## What the release still owes

- The shutdown button drawn differently from restart and lock, so the destructive
  one is not the same box with different words. (Both now ask before acting.)
- A frame of the media player's own menu bar in Arabic. The session exports
  `LANG=ar_EG.UTF-8` and the catalogues are on the image, but the frame is the
  proof and it does not exist yet.
- Sound proven three ways in one run: `wpctl status` showing a real sink, a
  `set-volume` the panel follows, and a file playing with the sink unmuted. A
  slider that shows 40% proves nothing.
- The installer's acceptance list in `docs/INSTALLER.md`, starting with the
  password it must set for the account it creates.

## The kit and the repository (12 December) — a release blocker

`antarlinux-kit.txt` is consumed, so it cannot simply be deleted: it is the kit as
one file, `README.md` tells a person to run `sh antarlinux-kit.txt`, the kit's own
workflow builds the full and Pro images by running it, and
`tests/ci-container-check.sh` unpacks it before building. So the second branch
applies.

- **The overlay directory and `ci/` in the repository are the only source.** The
  kit's 122 blobs are generated output, produced from them, never edited by hand.
- **The release ISO is built by the repository workflow from the directory**, which
  is the path every walk has exercised. The artefact we prove is the artefact we
  ship, and they are now the same path.
- **The kit's CI proves the kit**: `ci/check-kit-drift.py` compares every blob with
  the repository and exits non-zero on a difference. Run it before the kit's build,
  so a drifted kit fails instead of shipping.

On the day this was written the check reported 117 identical, 5 different, and the
five were not small:

| File | What the kit still said |
| --- | --- |
| `overlay/etc/sudoers.d/antar` | `%wheel ALL=(ALL:ALL) NOPASSWD: ALL` — the wide policy, while the repository was narrowed to `/sbin/apk` |
| `overlay-home/usr/local/bin/antar-sakhr-x11` | no weak-mode question, no timezone export, no locale export |
| `overlay/usr/local/bin/antar-store` | no installed index: the twenty-second wait between the click and the window |
| `ci/antar-ci-getty` | the older serial getty wrapper |
| `ci/antar-ci-sakhr` | the older walk, so a kit-built image would be walked by a different instrument |

A kit-built image was therefore not the image we proved, in five material ways, and
three of them were fixes made the same afternoon. The three fixes must be in the kit
before any release, whichever way the kit is maintained.
