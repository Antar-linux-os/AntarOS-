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
