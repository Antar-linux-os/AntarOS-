# The صخر session in the home edition

The home edition's desktop is the Sakhr shell. This note says what the session
is made of, why the default one is X11 and not labwc, and what has and has not
been proved about it. The numbers in it come from a boot of the image itself,
and the run that produced them is named where each one appears.

## What the session is

| Piece | What it does |
| --- | --- |
| `sakhr-shell` | The interface: the panel, the start menu, the quick settings, the desktop and its icon column. Built from the Sakhr repository at the commit written into `/etc/antar-sakhr-commit`. |
| `sakhr-session` | The session script the shell ships. With `SAKHR_COMPOSITOR=openbox` it starts the shell and then openbox, with the shell's own `rc.xml` and its own window theme. |
| `openbox` | The window manager: it opens, closes, moves and decorates every window that is not the shell's. |
| `picom` | The compositing manager. The menu and the quick settings fade with a window-opacity animation (160 ms and 140 ms); without a compositing manager an X11 window has no alpha and the fade is not drawn at all. |
| `antar-sakhr-x11` | The session entry: starts picom, then hands over to `sakhr-session`. |
| `labwc` | The compositor the shell's plan names for Wayland. Installed, with its session entry, and not the default. |

Three sessions ship in the image: **Sakhr** (`/usr/share/xsessions/sakhr-x11.desktop`,
the default that SDDM signs the live user into), **Sakhr on labwc**
(`/usr/share/wayland-sessions/sakhr.desktop`), and **Plasma**
(`/usr/share/wayland-sessions/plasma.desktop`, unchanged from the previous home
build). Nothing was removed: the Plasma desktop is still installed, and it is
still selectable at the login screen.

## Why the default is X11

Sakhr milestone 1 draws its panel, its start menu and its quick settings as
ordinary windows that position themselves with `setGeometry`, and its own
architecture note says so: the panel "is an ordinary frameless window, not yet a
`wlr-layer-shell` surface: that arrives with the session work".

On X11 a client's own geometry is what the server uses, so the panel lands at the
bottom of the screen, the menu opens above the start button and the quick
settings open above the panel's left end — the layout the design has. On
Wayland the compositor places a toplevel, not the client: under labwc those
three windows would be placed by the compositor, and the shell's fades would
have no compositor-side alpha to draw them with.

So the session that ships as the default is the one Sakhr's own repository
supports today (`SAKHR_COMPOSITOR=openbox`), and the Wayland session ships beside
it for the day milestone 2 makes the panel a layer-shell surface.

## What the boot test proves

The test is `.github/workflows/sakhr-test.yml`: it takes the staged image, boots
it in QEMU with 4 GB of RAM and four emulated cores, and drives the real session
with real input events from inside the guest (xdotool on the guest's own
display). It records the guest's screen while it does it.

