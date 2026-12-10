# Editions

Every edition is a separate image, a separate release and a separate ISO, built from the same kit. This page says what each one contains, which machine it is for, and how they differ in the build, so the difference is written down rather than implied by a package list.

| Edition | Desktop | Look | Machine it is for | Status |
|---|---|---|---|---|
| **Light** (`antar`) | LXQt with Openbox | As it ships today: the green Arabic wallpaper, the Arabic login, the current panel and theme | Old hardware: Pentium 4-class, about 768 MB, SiS 330 or similar, no usable GPU compositing | Shipping. 1.0.0 is this edition. |
| **Full** (`antarfull`) | LXQt with Openbox, plus Kvantum and picom | The Windows 11-ish look: neutral palette, bottom taskbar, rounded corners, Papirus icons, Inter with Noto Sans Arabic, shadows and blur | A modern machine with working GPU compositing and at least 2 GB of RAM | Planned: the next release after 1.0.0 and the read-through |
| **Pro** (`antarpro`) | KDE Plasma | KDE's own | A modern 64-bit machine | Exists in the kit, x86_64 only, not rebuilt on the current installer yet |
| **armv7** | LXQt | As the light edition | 32-bit ARM boards | Planned, described as verified under emulation only until it has run on real ARM hardware |

## The one thing that must not be blurred

**The Full edition will not run acceptably on the machine the light edition is for.** Picom composites on the processor when there is no GPU to composite on, and Kvantum paints widgets from SVG; on a Pentium 4 with about 768 MB and a SiS 330 that is slower than the desktop it would replace. The light edition keeps the look it has, and that is a decision, not an omission. `docs/DESKTOP-LOOK.md` records the per-item cost behind it.

The green Arabic wallpaper and the Arabic login screen stay in every edition unless Yahya says otherwise.

## How they differ in the build

- **Packages:** `packages/` for the light edition, `packages-pro/` for Pro, and `packages-full/` for Full when it is built.
- **Overlay:** `overlay/` for the light edition, `overlay-pro/` for Pro, and `overlay-full/` for Full. The Full edition's look lives in its overlay as files a new user inherits through `/etc/skel`, so it can be reverted by deleting them.
- **Image scripts:** `genapkovl-antar.sh` and `mkimg.antar.sh` for the light edition, the `*pro*` pair for Pro, and a `*full*` pair for Full.
- **Build mode:** `build.sh` takes `antar`, `antarpro` and, when it exists, `antarfull`.

## A name that currently means two things

The workflow's `build` input takes `full` or `preflight`, and today `full` means the light LXQt image. When the Full edition lands, that input becomes `edition: light | full | pro`, with `preflight` as its own input, so the word stops meaning two different images in two different places.

## Licensing

Nothing from a third-party theme is vendored into this repository. The panel theme, the Openbox theme, the Kvantum theme and the GTK CSS are ours. The third-party pieces are packages from Alpine's own repositories, and each one ships with its licence: Papirus icons (GPL-3.0-only), Kvantum (GPL-2.0-or-later), picom (MIT), Inter (OFL-1.1), Noto Sans Arabic (OFL-1.1).
