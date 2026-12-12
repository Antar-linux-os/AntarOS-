# The session's environment: one owner per fact

Every fact below was, at some point on 2026-12-12, written in two places and decided by the
wrong one. The rule that came out of that day is in `QA-CHECKLIST.md`: when one fact appears
twice, name which copy decides and make the other one read it. This page is the list of facts
that decide what a session looks like, who owns each one, and how the walk reads it back.

| Fact | Owner | Who reads it | How the walk reads it |
| --- | --- | --- | --- |
| Language and desktop name | `/etc/profile.d/00-antar-lang.sh`, sourced by `/usr/local/bin/antar-lxdm` before it execs lxdm | the display manager, the session, every login shell | `session_env lang=… language=…` from `/proc/<sakhr-shell>/environ`, and `walk_env` at the top of the walk |
| The C library's locale path | the same file: `MUSL_LOCPATH=/usr/share/i18n/locales/musl` | musl's `setlocale`, and through it GTK's text direction | `musl_locpath=`, `locale_month=` (LC_TIME) and `ctype_ar_alpha=` (LC_CTYPE), each beside its C-locale comparison |
| GTK4's renderer | the same file: `GSK_RENDERER=cairo` | every GTK4 program | `gsk_renderer=` and the player's own `/proc` environment |
| Keyboard layouts and toggles | `data/xkb-options` in the Sakhr repository, applied by `/etc/xprofile` and `antar-setup` | X, through `setxkbmap` | `xkb_query=`, `xkb_layouts=`, `xkb_grp:*_toggle=present/MISSING` |
| Caption button order | `sakhr-session`, from `LANG`, into the runtime copy of the openbox config | openbox | the session logs `caption layout=… from LANG=…`; the frame is the verdict |
| Window theme | `data/themes/Sakhr/openbox-3`, installed to `/usr/share/themes/Sakhr` | openbox | `theme_dir=`, `theme_files=`, `theme_glyph=<name> <sha256>` |
| The font | `fontconfig`'s default, plus the shell's own family list in `src/core/theme.cpp` | every program that draws text | `font_default=`, `font_arabic=`, `font_sans=`, `font_local_conf=`, from `fc-match` |
| Which desktop this is | the same file as the language: `XDG_CURRENT_DESKTOP=LXQt` | GTK and Qt, for theme and platform selection | `session_env desktop=` from the session shell's `/proc` |
| Privilege policy | `/etc/sudoers.d/antar`, narrowed to the store's apk path | sudo | `sudo -n -l` as the live user, and the root side prints the file |

## What each of these cost before it was one owner

- **The language.** Four copies: the lxdm init script's command line, `/etc/xprofile`,
  `00-antar-lang.sh`, and the file the installer writes. The init script decided, so an
  installed system whose user chose English still started its graphical session in Arabic
  while its login shells used the choice.
- **The locale path.** The package that ships musl's definitions sets `MUSL_LOCPATH` in
  `/etc/profile.d`, which the graphical session never reads. `setlocale` failed while
  `LANGUAGE` kept the translations working, so Arabic strings appeared in a left-to-right
  frame. Two roads, one blocked, and only one of them visible in a screenshot.
- **The renderer.** Celluloid failed to map a window on one run and opened on the next with
  nothing but `GSK_RENDERER=cairo` set. A wrapper per application is the shape that has to be
  remembered at each new call site.
- **The keyboard toggles.** The image set one toggle and the shortcuts document promised two,
  and the probe passed both because it set them itself before checking them.
- **The caption order.** The window manager put close innermost while the GTK window beside it
  put close at its left edge: one screen teaching two opposite rules. The order is a fact
  about the language, so it is decided with the language.
- **The C library's other categories.** musl implements two categories, `LC_CTYPE` and
  `LC_MESSAGES`. The rest are accepted and do nothing, so `date +%B` prints English however
  correct `MUSL_LOCPATH` is. The session reads `ctype_ar_alpha=1` and `locale_month=December`
  in the same breath, which is what a working musl locale looks like. Dates in a terminal are
  English on this distro by construction; the panel clock is Arabic because Qt formats it
  through CLDR and never asks libc. That is a property of the C library, not a gap in the work.
- **The privilege policy.** `sudo -n apk` worked while `/etc/sudoers.d/antar` printed empty as
  root. The effective policy is right - `(root) NOPASSWD: /sbin/apk` and nothing else - but
  the file the repository ships is not the file that grants it, and on an installed system
  that file is the one that gets copied.

## The rule for anything added here

A fact in this table has exactly one writer. Everything else reads that writer, and the walk
prints the reading so the next person can tell the system's state from the harness's. A fact
that cannot be read back from a running session does not belong in this table; it belongs in a
comment beside the code that uses it.
