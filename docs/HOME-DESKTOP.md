# Which desktop the home edition runs

Recorded 2026-12-10. Home is for the ordinary user who knows nothing, on a modern
machine: **4 GB of RAM or more, with GPU compositing**. The question here is which
desktop that user should meet, and what the answer rests on.

## The decision

**Home runs XFCE 4.20, modified until it looks like Windows 11.** That was chosen
directly, before the recommendation below reached the conversation, and it is not
reopened here. The light edition stays LXQt, unchanged.

`xfce4-session` 4.20.4-r0 and `xfwm4` 4.20.0-r1 are in v3.25 community for x86_64, so
the desktop itself needs no packaging of our own. What home adds on top is ours: one
bottom panel with the start menu at the left, Papirus icons, a proper Arabic face with
right-to-left layout, window shadows and effects, and the Windows 11 shape.

Because XFCE is not the desktop 1.0.0 proves, the first home build has to prove its own
session before anything is claimed about it: a 4 GB guest, a session that reaches the
desktop on its own, a frame taken after it settles, and an idle memory figure read from
that guest. Until that exists, nothing in this repository says XFCE home works.

The Plasma research below stays as the alternative that was recommended and not taken,
with the evidence it rested on, so the decision carries its reasoning.

The answer below is a recommendation with its evidence, not a decision already taken.
Nothing has been installed or measured yet; the one number that decides between the
options, idle memory after login, is produced by the first home build.

## What was asked for

GNOME, or KDE Plasma, or a face built specially to look like Windows 11.

## What Alpine 3.25 actually ships

Checked against Alpine's own package index and the aports tree, on 2026-12-10:

| Package | Version | Branch | Repository | Built |
|---|---|---|---|---|
| `plasma-desktop` | 6.8.4-r0 | v3.25 | community, x86_64 | 2026-12-02 |
| `plasma-workspace` | 6.8.4-r0 | v3.25 | community, x86_64 | 2026-12-02 |
| `gnome-shell` | 51.2-r0 | v3.25 | community, x86_64 | 2026-12-03 |

- Plasma is packaged and current on the branch we build on. There is **no meta
  package**: neither `plasma` nor `plasma-meta` exists, so an image has to name its
  parts. `plasma-desktop` alone is 14.5 MiB compressed and 24.4 MiB installed, with 85
  dependencies; `plasma-workspace` adds `kwin`, `pipewire-session-manager`,
  `accountsservice`, `kde-cli-tools`, `kio-extras` and `xdg-desktop-portal-gtk`.
- GNOME is packaged too, and its APKBUILD on `3.25-stable` builds with
  `-Dsystemd=false` and depends on `elogind`. So the claim that GNOME cannot run
  without systemd is not true of Alpine's packaging. What is true is that it needs
  `elogind` and drags `networkmanager`, `pipewire`, `ibus` and `gnome-control-center`
  with it.

## The login defects, and whether they are still there

The project whose installer shape we borrow (`netrunner01/alpine-desktop-setup`, MIT)
left Plasma out because of two documented upstream problems. Both were checked on
2026-12-10 rather than taken on trust:

- **aports #18168, "sddm fails to start on boot"** — still open. Opened 2026-05-05,
  last updated 2026-11-20, nine comments. The reported symptom is that SDDM does not
  come up on boot and needs `rc-service sddm stop && rc-service sddm start` from a tty.
- **aports #18372, "community/sddm: incomplete depend() causes intermittent startup
  flakiness"** — still open. Last updated 2026-10-03, assigned to the KDE maintainer.
  The reporter's fix is adding `elogind` to SDDM's initd dependencies and disabling
  `seatd`.
- The file itself, not the issue: `community/sddm/sddm.initd` on `3.25-stable` still
  declares `need dbus localmount` and no `elogind`. **The cause is still in the
  branch.**

Both defects belong to SDDM, the display manager, not to the Plasma session. That
distinction is what makes the recommendation below possible.

## The recommendation

**Plasma 6.8.4 as home's desktop, started by our own Arabic login screen instead of
SDDM**, with the Windows 11 face as a Plasma theme on top, plus Papirus and Inter with
Noto Sans Arabic, and one bottom panel with the start menu at the left.

Why:

1. It is packaged and current on the branch we build on, with no patching of our own.
2. It is the only packaged option that is already Windows-shaped: bottom taskbar, start
   menu at the left, tray at the right, window buttons at the right, one Settings
   application. GNOME is the furthest thing from that: a top bar, an Activities
   overview, and no desktop icons by default.
3. It does not use SDDM, so neither open defect above applies. Our own login screen is
   proven in 1.0.0 and starts an LXQt session today; the same login screen starting a
   Plasma session is the thing to test.

**Fallback, if that test fails:** the plan already recorded in `docs/DESKTOP-LOOK.md`,
LXQt with picom and Kvantum. It keeps every promise already written down, and it is the
option whose behaviour is measured.

## How the first home build will be made

Packages, checked on the v3.25 index rather than assumed:

| Package | Version | Why |
|---|---|---|
| `xfce4` | 4.20-r0 | The meta package for the desktop itself |
| `xfce4-whiskermenu-plugin` | 2.10.1-r1 | The start menu that reads like Windows' own: one button, a search box, favourites |
| `xfce4-notifyd` | 0.9.7-r2 | Notifications |
| `xfce4-screenshooter` | 1.11.3-r0 | Screenshots, which 1.0.0 already promises on the Print Screen key |
| `thunar`, `thunar-volman`, `xfce4-terminal` | 4.20.x | Files and the terminal |

The display manager stays **lxdm**, which 1.0.0 proves, so home inherits a login screen
that works and avoids SDDM and its two open defects entirely.

Kit changes, in this order:

1. `packages-home/`: a copy of `packages/` whose live list carries XFCE where the light
   list carries LXQt, and everything else unchanged (Arabic fonts, drivers, installer,
   store, tools).
2. Home needs its own pair of the two files mkimage loads, because mkimage sources
   `mkimg.<profile>.sh` and runs `apkovl` by name: `mkimg.antarhome.sh` and
   `genapkovl-antarhome.sh`. They are thin: the shared body moves into functions that
   take the package directory, the overlay directory, the image name and the hostname
   as variables, and each edition's pair sets those. The light edition's pair keeps the
   values it has today, so its build is the build it is now.
3. `overlay-home/`: the look. Empty at first, so the first build proves the stock XFCE
   session and nothing else.
4. `build.sh` accepts `antarhome`, sets `ANTAR_MODE=antarhome`, and passes
   `--profile antarhome`; the workflow guard stops refusing `edition=home`.

The first build has to show, before any look work: the session reaching the XFCE desktop
on its own in a 4 GB guest, a frame taken after it settles, `free -m` read from that
guest, and the boot and install proofs still passing. Only then does the look go on top.

## What is not known yet

- **Idle memory after login, for Plasma and for the fallback.** Not measured. This is
  the number that decides, and the first home build produces it: a 4 GB guest, `free -m`
  once the desktop has settled, and a frame taken after it.
- **Whether a Plasma session starts cleanly under our own login screen on 3.25.** Not
  tried. The build that tests it either shows a Plasma desktop in a frame or it does
  not, and the answer is recorded here either way.
- **Disk cost on the ISO.** Plasma is the largest addition proposed so far; the 32-bit
  image is 1,940,455,424 bytes against a 2,147,483,648-byte one-file limit, so home has
  to fit in its own image and the number gets measured, not estimated.

## Sources

- Package index: `https://pkgs.alpinelinux.org/packages?name=plasma-desktop&branch=v3.25&arch=x86_64`,
  the same for `plasma-workspace` and `gnome-shell`.
- aports issues: `https://gitlab.alpinelinux.org/alpine/aports/-/issues/18168` and
  `.../18372`.
- Files read directly: `community/sddm/sddm.initd`, `community/gnome-shell/APKBUILD`,
  `community/plasma-workspace/APKBUILD`, all at `ref=3.25-stable`.
