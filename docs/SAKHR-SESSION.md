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
the one the live user gets), **Sakhr on labwc**
(`/usr/share/wayland-sessions/sakhr.desktop`), and **Plasma**
(`/usr/share/wayland-sessions/plasma.desktop`, unchanged from the previous home
build). Nothing was removed: the Plasma desktop is still installed. The home
edition boots straight into Sakhr with no greeter, which is the right shape for a
single-user machine; a greeter and more than one user are the Pro edition's job,
and its path is kept below.

## How the session starts, and why not from the display manager

The home image starts the session from an OpenRC service, `antar-session`. It
starts `Xorg` on vt7 with a cookie in `/run/antar-xauth`, allows the desktop user
on that display (`xhost +si:localuser:antar`), and then runs `antar-sakhr-x11` as
that user. The build installs the service and takes sddm's runlevel link away,
behind the `ANTAR_CI_SAKHR_SESSION` switch in `build.sh`. With the switch off the
image is what it was before, with sddm in charge, and that path stays in the tree
on purpose: it is where the Pro edition's greeter and multiple users belong.

The reason for the service is a wall sddm hits on this image and not on a bare
Alpine one. On a bare Alpine 3.25 image the same sddm runs the session's command.
Here it does not: sddm logs `Session started true` and the session's command
never runs at all. A marker entry at the top of `/etc/X11/Xsession.d/`, which
writes a file before anything else, left no file, so the command was never
reached rather than reached and failed. What the log does say is `Failed to take
control of /dev/tty7` and `Auth::HELPER_TTY_ERROR`. That is sddm's helper: it
starts the session's command as the desktop user and takes control of the
terminal first, and the kernel refuses because the X server sddm started already
owns that VT. The helper exits before it execs, which is why sddm's own verdict
is that the session started.

The difference between the two images is elogind: bare Alpine 3.25 has no logind
provider, and this image has elogind. So the home edition starts its session the
way a single-user appliance does, and the display-manager path is kept, not
deleted.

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

The test is the `sakhr-boot` job in `.github/workflows/build.yml`: it takes the
staged image (the `stage-1.2.0-*` draft release), boots it in QEMU with 4 GB of
RAM and four emulated cores, and drives the real session with real input events
from inside the guest (xdotool on the guest's own display). It records the
guest's screen while it does it, and it writes a picture at every step of the
walk, so a step that does nothing is visible as a picture that did not change.

## The desktop user has to be able to open the display

The session runs as `antar` on an X server that root started, so the first thing
the service does after X is up is make sure that user can reach it. It used to do
that with a name-based grant (`xhost +si:localuser:antar`) two seconds after
starting X. On 12 December that printed `could not allow the desktop user on :0`
on every boot of the image, because the server was not answering yet, and the
session died with no window and no reason: picom, openbox and the shell each
failed to connect, and the only trace was the first failed write to the runtime
directory.

The service now waits for the server to answer, then copies the cookie into a file
`antar` owns and passes that file as the session's `XAUTHORITY`. Nothing needs the
server to agree first, and the display is no more open than it was: one cookie, one
owner, mode 0600.

The display-manager path has the same constraint in a worse form. On an image
where sddm starts the session, the X on `:0` belongs to sddm, `/run/user/104`
belongs to sddm, and the desktop user cannot open the display at all: run as
`antar`, `sakhr-shell --weak-mode` aborts with `qt.qpa.xcb: could not connect to
display :0` and exits 134. Home does not ship that path, but anyone who installs a
display manager on top of this image, or who builds it without
`ANTAR_CI_SAKHR_SESSION=1`, gets a dead desktop whose only symptom is a client
aborting. The build now refuses that mismatch instead of producing it.

## The only path that produces a desktop

Worth saying plainly, because it is a fragile place to be: `antar-session` is currently
the only thing in this project that puts a desktop on a screen. The other editions start
one from lxdm, and `overlay/etc/init.d/lxdm` was committed as mode 100644 with nothing
to chmod it, so OpenRC has never run it: the light edition and the installer ISO have
never shown a graphical session, and nothing said so because a service that does not
start looks the same as a session that starts and fails. Three more files carry the same
mode and the same silence (`antar-terminal`, `antar-trust-launchers`, `antar-welcome`).

So the home edition's session service is not a convenience - it is the only working
route, and any change that makes it depend on the display manager again takes the last
desktop with it. The fix for the modes belongs to the installer work; this note is here
so that the reason the session service exists is not forgotten in the meantime.

## Which Sakhr tree the image is built from

The build takes a `sakhr_ref` input and compiles the Sakhr repository at that
commit. The rule that follows from the store being missing from the image is a
short one, and it is a rule about the branch, not about the store:

**The image must be built from a tree that contains `main`.** A long-lived
branch that `main` cannot see is how a whole application went missing without a
single failure anywhere: on 12 December the image was built from
`work/session-socket-fix-v2`, whose `src/apps/` holds the file manager and the
settings app and nothing else. `origin/main` holds `src/apps/store`, a
`sakhr-store` target and its install rule, and `main` is not an ancestor of that
branch. The store launcher in the image execs `/usr/bin/sakhr-store`, which no
apk in that image contains, so المتجر cannot open, and the first evidence of it
was a walk that reported a window that did not appear.

The shape to keep:

- A session branch is a named, short-lived delta on top of `main`, merged back
  as soon as its walk passes.
- A fix that belongs to another application travels as that application's
  source, not as a rebuilt shell that happens to lack it.
- When a window does not open, the first question is whether its binary is in
  the image at all, not whether it started.

This was found on 12 December, after a build from `aec770c`. The order agreed
then: bring `src/apps/store` across on its own, build it, walk it; then merge
`main` into the session branch as a deliberate step with its own walk; then the
image builds from `main` or from `main` plus a delta.

