# Which programs home carries, and which wait in the store

His list, pruned by his own rule: add only the important ones, one browser rather
than two, and where two programs do the same job keep the single most reliable one.
Everything is checked against Alpine 3.25 (`pkgs.alpinelinux.org`, v3.25, x86_64).

This version is re-derived from the build after home moved to KDE Plasma on
2026-12-10. The previous version was pruned against XFCE, and it refused okular,
gwenview, kate and dolphin as duplicates of XFCE programs. With Plasma as the
desktop that judgement reverses: those are the native ones, and the XFCE programs
for the same jobs are the duplicates.

## Where a program can be, and how each list is used

Three places: **in the image** (works with no network, costs ISO space), **in the
store** (one click, needs network, costs nothing in the image), **not offered**.

The lists are not one list, and the difference matters:

- The **live image** is built from `milestone1.list` plus `installer.list`,
  `drivers.list` and `target.list` (`build.sh`, line 152). Everything in it runs
  from RAM with no network.
- The **installed system** additionally gets `everyday.list`, `extras.list` and
  `heavy.list`, which the installer copies from the on-disc repository.
- All of the lists are copied to `/usr/share/antarlinux/packages/` so the store
  and the installer read the same files the build did.

## In the image, one program per job

| Job | Program | Why this one |
| --- | --- | --- |
| Browser | `firefox` | The one browser. Chromium is the same job; one is enough. |
| Video | `vlc` with `vlc-qt` | Plays what a Windows user drops on it, and they recognise it. |
| Music | `audacious` | A player for a folder of songs, which is a different job from video. |
| PDF | `okular` | KDE's reader, part of the desktop already installed. `evince` is the same job in GTK. |
| Text | `kate` | KDE's editor, opens in a second, no project folders. |
| Calculator | `kcalc` | The keys a calculator has, in the desktop's own toolkit. |
| Archives | `ark` with `7zip` | Double-click a `.zip`, `.7z` or `.rar` and it opens. |
| Pictures | `gwenview` | Double-click an image, in the desktop's own toolkit. |
| Photo editing | `gimp` | The one serious editor. |
| Drawings | `inkscape` | Vector drawings. |
| Sound | `plasma-pa` | Per-application volume in the panel, which is where a Windows user looks for it. |
| Bluetooth | `bluedevil` | Pair a headset from the panel. |
| Network | `plasma-nm` | Wi-Fi from the panel, no terminal. |
| Printing | `cups` with `system-config-printer` | Add a printer from a window. `hplip` is HP-only and large; it belongs in the store. |
| Files | `dolphin` | The desktop's file manager, so double-clicking a folder lands somewhere familiar. |
| Terminal | `konsole` | Available and never required. |
| Screenshots | `spectacle` | Print Screen does something. |
| Settings | `systemsettings`, `kinfocenter`, `plasma-systemmonitor` | Display, sound, network, keyboard, appearance and accounts from one place. |
| Office | `libreoffice-writer`, `libreoffice-calc`, `libreoffice-impress` | Already in the image; a new user opens a document offline. |
| Mail | `thunderbird` | One mail program. |
| Messaging | `telegram-desktop` | One messaging program. |
| Torrents | `qbittorrent` | One torrent client. |
| Recording | `obs-studio` | Recording and streaming. |
| Video editing | `kdenlive` | KDE's editor, the desktop's own. |
| Audio editing | `audacity` | The one audio editor. |
| Scanning | `simple-scan` | A scanner works from a window. |

## What the installer adds to the installed system

`everyday.list`: `qps` (processes), `gparted` (partitions), `htop` (system load),
`7zip`, `ffmpeg`, `qbittorrent`, `networkmanager`, `system-config-printer`.

`extras.list`: the three LibreOffice programs. `heavy.list`: `wine`, for Windows
programs, installed only when it is asked for.

## In the store, one click, with a sentence each

`wine` is the only program that is genuinely store-only: it is 287 MB on 32-bit
and 494 MB on 64-bit, and a minority needs it.

`hplip` moved here from the image: it is HP-only and large, and belongs to the
people who own an HP printer rather than to everyone's disc.

## Not offered

| Item | Why |
| --- | --- |
| `chromium` | Second browser; Firefox is the one. |
| `mpv` | Second video player; VLC is the one. |
| `mousepad`, `gedit` | Second and third text editors; kate is the one. |
| `ristretto` | Second image viewer; gwenview is the one. |
| `xarchiver`, `file-roller` | Second and third archive managers; ark is the one. |
| `galculator` | Second calculator; kcalc is the one. |
| `evince` | Second PDF reader; okular is the one. |
| `blueman` | Second Bluetooth applet; bluedevil is the one. |
| `pavucontrol` | Second volume mixer; plasma-pa is the one. |
| `network-manager-applet` | Second network applet; plasma-nm is the one. |
| `gnome-software` with `flatpak` | A second app store next to ours. Ease says one place to install things, and ours explains each program in a sentence. |
| `kdeconnect` | Packaged for 3.25, and a candidate later; it is not needed to use the machine. |
| `whatsapp-for-linux`, `discord`, `nm-tray` | Not packaged for Alpine 3.25. |

## What changed when home became Plasma

Removed from the image: `mousepad`, `ristretto`, `xarchiver`, `galculator`,
`evince`, `pavucontrol`, `blueman`, `mpv`, `hplip`. Added: `gwenview`, `okular`,
`kcalc`. Removed from the installed set: `gedit`, `mpv`, `evince`, `pavucontrol`,
`network-manager-applet`, `blueman`, `hplip`, `file-roller`.

Each removal is a program whose job is done by a KDE program already in the
image, and each pair was a duplicate of the same job, which his own rule forbids.
