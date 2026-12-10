# Editions

Every edition is a separate image, a separate release and a separate ISO, built from the same kit. This page says what each one contains, which machine it is for, and how they differ in the build, so the difference is written down rather than implied by a package list.

| Edition | Desktop | Look | Machine it is for | Status |
|---|---|---|---|---|
| **Light** (`antar`) | LXQt with Openbox | As it ships today: the green Arabic wallpaper, the Arabic login, the current panel and theme | Old hardware: Pentium 4-class, about 768 MB, SiS 330 or similar, no usable GPU compositing | Shipping. 1.0.0 is this edition. |
| **home** (`antarhome`) | XFCE 4.20, modified to look like Windows 11 | The Windows 11-ish look, and the Windows habits a new user arrives with | **4 GB of RAM or more, with GPU compositing, on 64-bit x86 only.** Home is for the ordinary user who knows nothing, not for a weak machine; there is no 32-bit home, and the light edition keeps both architectures | Next: starts the moment 1.0.0 is published, ahead of armv7 |
| **Pro** (`antarpro`) | KDE Plasma | KDE's own | A modern 64-bit machine | Exists in the kit, x86_64 only, not rebuilt on the current installer yet |
| **armv7** | LXQt | As the light edition | 32-bit ARM boards | Planned after home, described as verified under emulation only until it has run on real ARM hardware |

## Which desktop home runs

**XFCE 4.20, modified until it looks like Windows 11.** Chosen on 2026-12-10. Plasma
was the alternative recommended for its Windows-shaped defaults and is recorded, with
the evidence and the two open SDDM defects behind it, in `docs/HOME-DESKTOP.md`. XFCE is
not the desktop 1.0.0 proves, so home's own build has to prove its session, its frame
and its idle memory before anything is claimed for it.

## The machine each edition is built for

Two numbers, kept apart on purpose, because mixing them is how an edition stops being
honest about what it will run on:

- **Light: Pentium 4-class, about 768 MB of RAM, SiS 330 or similar, no usable GPU
  compositing.** That is the machine the light edition exists for, and it is the machine
  every light decision is measured against.
- **Home: 4 GB of RAM or more, with GPU compositing.** Home is for the ordinary user who
  knows nothing, on a modern machine. 4 GB is the number it is built to, and a decision
  that would cost more than that class of machine affords is not a home decision.

A refusal recorded in `docs/DESKTOP-LOOK.md` that rested only on the light edition's
processor does not carry over to home. Those were revisited when home's number was set,
and each one now says what it costs on a 4 GB machine.

## What the home edition is for

Not a showpiece: the edition for a person who has just come from Windows and wants the everyday things to be where they expect them. That is a requirement on the design, not a slogan, and it is what the edition is judged on:

- **Familiar places.** The start button at the left of a single bottom taskbar, the clock at the right, the desktop icons where a Windows user looks for them, and the window buttons on the right of the title bar.
- **Settings where they are looked for.** Display, sound, network, keyboard, appearance and user account reachable from one obvious place, each opening the real setting rather than a stub.
- **Nothing that needs a terminal.** Every task the edition advertises can be done with the mouse. A terminal is available and is not required.
- **A store that explains itself.** Every program in the store carries a line saying what it is for, from an index built with the image itself rather than from AppStream, whose descriptions Alpine does not guarantee for every package.
- **One installer, in the same style.** The graphical installer, in Arabic and English, with a summary before the disk is erased and an end screen that says what to do next.

## The installer, and what we take from the project he sent

`netrunner01/alpine-desktop-setup` (MIT, x86_64 only) was sent as a model for the installer. What we take is its **approach**: a graphical front end that wraps Alpine's own `setup-alpine` and `setup-disk` instead of carrying its own partitioning code. Our installer already works that way, which is why the 1.0.0 installer writes through `setup-disk` and not through code of ours.

What we do **not** take is its installer itself, for one concrete reason: its own README says a network connection is required, and it downloads the desktop at first start. Our installer's proven property is that it installs a complete desktop from the disc with no network at all. Swapping that for a network-dependent installer would undo the one thing the release exists to fix.

So the home edition keeps our installer, and takes from theirs what does not need a network: the shape of the steps, a plain summary before anything is erased, and wording a Windows user recognises. If that judgement is wrong, it is worth arguing about before the edition is built, not after.

## The one thing that must not be blurred

**The home edition will not run acceptably on the machine the light edition is for.** Picom composites on the processor when there is no GPU to composite on, and Kvantum paints widgets from SVG; on a Pentium 4 with about 768 MB and a SiS 330 that is slower than the desktop it would replace. The light edition keeps the look it has, and that is a decision, not an omission. `docs/DESKTOP-LOOK.md` records the per-item cost behind it.

The green Arabic wallpaper and the Arabic login screen stay in every edition: not replaced, not recoloured, and no second default wallpaper added. A wallpaper is changed only after the picture has been shown and approved.

## How they differ in the build

- **Packages:** `packages/` for the light edition, `packages-pro/` for Pro, and `packages-home/` for home when it is built.
- **Overlay:** `overlay/` for the light edition, `overlay-pro/` for Pro, and `overlay-home/` for home. The home edition's look and settings live in its overlay as files a new user inherits through `/etc/skel`, so they can be reverted by deleting them.
- **Image scripts:** `genapkovl-antar.sh` and `mkimg.antar.sh` for the light edition, the `*pro*` pair for Pro, and a `*home*` pair for home.
- **Build mode:** `build.sh` takes `antar`, `antarhome` and `antarpro`.
- **Workflow input:** `edition: light | home | pro`, with `preflight` as its own boolean. `home` builds on x86_64 and stops at the first step on any other architecture; `pro` does the same; `light` builds both.

## Licensing

Nothing from a third-party theme is vendored into this repository. The panel theme, the Openbox theme, the Kvantum theme and the GTK CSS are ours. The third-party pieces are packages from Alpine's own repositories, and each one ships with its licence: Papirus icons (GPL-3.0-only), Kvantum (GPL-2.0-or-later), picom (MIT), Inter (OFL-1.1), Noto Sans Arabic (OFL-1.1).

The one third-party project whose ideas we follow is `netrunner01/alpine-desktop-setup` (MIT, Copyright (c) 2026 Arthur Clark). No file from it is copied into this repository; the commit that implements anything taken from it says which idea and where it came from.

## Windows and Debian programs in home

Verified against Alpine 3.25 (`pkgs.alpinelinux.org`, v3.25, x86_64) on 2026-12-10.

**Wine: a store entry, not preinstalled.** `wine` 11.21-r0 is in `community` for
x86_64, 151.2 MiB to download and 478.5 MiB installed. The 3.25 APKBUILD builds it
with `--enable-win64 --enable-archs=x86_64,i386` and i686-w64-mingw32 cross
compilers, so 32-bit Windows programs run inside the 64-bit Wine through Wine's own
WoW64, with no 32-bit host libraries and no multilib. It is a store entry because
478.5 MiB would break the one-ISO-under-2-GiB rule on its own, and because a
beginner gets a first-run wait they did not ask for from a preinstalled Wine.
A right-click "Open with Wine" association ships in the image so a double-clicked
`.exe` opens once Wine is installed. Not yet tested in a guest; the association is
tested before it is described as working.

What 3.25 does not package: `winetricks` and `wine-mono`. Programs that need .NET
Framework will fail, and with no network in home there is no in-OS way to fix that.
`wine_gecko` 2.47.4 is packaged, so embedded HTML works once it is installed.

**A `.deb` cannot be installed by double-click, and home says so.** `dpkg` 1.23.7-r0
is in `main` (1.0 MiB installed) and unpacks a `.deb` and runs its maintainer
scripts, but those scripts call Debian tools that are not here, and the binaries
inside are built against glibc while this system is musl. `gcompat` 1.1.0-r5
(87.8 KiB) runs a fair number of simple glibc binaries and is not a Debian userland.
The workable path, if it is ever wanted, is a store entry that installs `proot`
5.4.0-r2 (193.9 KiB, no root needed) plus a prepared Debian rootfs of 300 to 400 MB,
with a wrapper that installs the `.deb` into that rootfs and adds a menu entry that
launches it inside. It is not the same thing as installing a `.deb` into the system,
it is a few days of work, and it must be proven in a guest before it is promised.
It is not in the first home release.
