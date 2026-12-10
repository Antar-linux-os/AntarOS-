# Which programs home carries, and which wait in the store

His list, pruned by his own rule: add only the important ones, one browser rather
than two, and where two programs do the same job keep the single most reliable one.
Everything is checked against Alpine 3.25 (`pkgs.alpinelinux.org`, v3.25, x86_64).

Three places a program can be: **in the image** (works with no network, costs ISO
space), **in the store** (one click, needs network, costs nothing in the image),
**not offered** (either it does not exist for this system, or it duplicates
something already there).

## In the image

| Job | Program | Why this one |
| --- | --- | --- |
| Browser | `firefox` | The one browser. Chromium is the same job; one is enough. |
| Video and audio | `vlc` with `vlc-qt` | Plays everything a Windows user drops on it, and they recognise it. `mpv` plays the same files with a face nobody knows. |
| PDF | `evince` | Opens a PDF on double-click with no setup. `okular` needs the KDE stack for the same job. |
| Text | `mousepad` | The XFCE editor: opens in a second, no project folders. `gedit`, `gnome-text-editor` and `kate` are three more of the same job. |
| Calculator | `galculator` | One window, the keys a calculator has. `gnome-calculator` pulls the GNOME stack for the same keys. |
| Archives | `xarchiver` with `p7zip` and `unrar` | Double-click a `.zip`, `.7z` or `.rar` and it opens. `file-roller` is the same job in GNOME clothing. |
| Pictures | `ristretto` | Double-click an image. `gwenview` is KDE. |
| Sound | `pavucontrol` | Volume per program, the one thing XFCE's own mixer does not show. |
| Bluetooth | `blueman` | Pair a headset from a window. |
| Network | `networkmanager` with `xfce4-network-manager-plugin` | Wi-Fi from the panel, no terminal. `nm-tray` is not packaged for 3.25. |
| Printing | `cups` with `system-config-printer` | Add a printer from a window. `hplip` is HP-only and large; it belongs in the store for people who own one. |

## In the store, one click, with a sentence each

`libreoffice-writer`, `libreoffice-calc`, `libreoffice-impress` (office documents),
`thunderbird` (mail), `telegram-desktop` (messaging), `qbittorrent` (torrents),
`gimp` (photo editing), `inkscape` (drawings), `audacity` (audio editing),
`obs-studio` (recording and streaming), `kdenlive` (video editing),
`simple-scan` (scanners), `hplip` (HP printers), `wine` (Windows programs).

They are here rather than in the image because each one is either large or needed
by a minority, and the image is already at its size ceiling.

## Not offered

| Item | Why |
| --- | --- |
| `chromium` | Second browser; Firefox is the one. |
| `mpv` | Second video player. |
| `okular`, `gwenview`, `kate`, `kdeconnect` | The KDE stack, for jobs the image already covers with XFCE programs. `kdeconnect` is the only one with no XFCE equivalent; it is a candidate later, not now. |
| `gedit`, `gnome-text-editor`, `gnome-calculator`, `gnome-calendar`, `gnome-clocks`, `file-roller` | Duplicates of programs above. |
| `gnome-software` with `flatpak` | A second app store next to ours. Ease says one place to install things, and ours explains each program in a sentence. |
| `whatsapp-for-linux` | Not packaged for Alpine 3.25. |
| `discord` | Not packaged for Alpine 3.25. |
| `nm-tray` | Not packaged for Alpine 3.25. |
| `ffmpeg`, `vlc-plugin-ffmpeg` | `ffmpeg` is a library here, not a program for a beginner; VLC 3 links it directly and there is no separate plugin package in 3.25. |
