# The install gate: what it proves, and which of its checks to distrust

One page for whoever runs this gate next. Companion to
[install-to-disk.md](install-to-disk.md).

## What it runs

`installmode=setup-disk`, boots=all (or `installonly=true` to run this step
alone): the ISO boots with a blank virtio disk attached, the guest runs the
installer non-interactively against `/dev/vda`, the disk is then booted again
without the ISO, and finally booted a third time to check that a plain boot
still reaches a login prompt instead of the CI probe.

## The checks

| check | what it reads |
| --- | --- |
| `install_run` | the installer's own end marker, `ANTAR_CI_INSTALL_END rc=0` |
| `installed_boot` | the installed system reached the guest probe's end marker |
| `installed_network` | `NET_INSTALLED=PASS` from the installed system |
| `installed_tty0` | `boot_console_tty0: yes`, the installed boot entry carries `console=tty0` |
| `plain_boot_login_prompt` | a boot without the ISO ends at `login:` and the probe never ran |
| `installed_frame` | a captured frame of the installed desktop with more than 5000 bright pixels |
| `installed_signin` | `GREETER_LOGIN=PASS` in the installed serial log |
| `start_menu_opens` | the menu frame is more than 20,000 bright pixels brighter than the desktop frame |
| `store_works` | the store was alive after 37 s **and** its frame is 20,000 pixels brighter than the desktop frame |

The first five are the install question. The last four read the screen.

## Result on the kwin Home image (build 1.1.0, run 48855180451)

```
install_run=PASS          installed_frame=FAIL   (desktop capture 72 bright pixels)
installed_boot=PASS       installed_signin=FAIL
installed_network=PASS    start_menu_opens=yes   (menu capture 76,016 bright pixels)
installed_tty0=PASS       store_works=FAIL       (store alive 37 s, frame 13,905)
plain_boot_login_prompt=yes
```

Read together, those numbers say: the installer works, the installed disk
boots on its own, the network and console are right, and the desktop does
paint. What fails is the screen later on.

## The flip

The login helper samples `/sys/class/drm/card0-Virtual-1/dpms` every two
seconds for five minutes after sign-in:

```
t=2s dpms: card0-Virtual-1=On
t=60s heartbeat: card0-Virtual-1=On
t=120s heartbeat: card0-Virtual-1=On
t=180s heartbeat: card0-Virtual-1=On
t=240s heartbeat: card0-Virtual-1=On
t=300s heartbeat: card0-Virtual-1=On
final dpms: card0-Virtual-1=On
```

The guest probe reads `Off` when it looks after that, and its own
eighty-second watch sees no change. At that point `kscreen-doctor --dpms on`
does not restore the output (`KSCREEN_DPMS_AFTER=Off`, `KSCREEN_DPMS_SETTLED=Off`)
even though kwin, plasmashell and the store are all running in an active
Wayland session. So this is not an idle blank that input or a DPMS request
recovers: the compositor's output is gone while the session lives.

A session can be alive while the screen is gone. Anything measured from a
frame after roughly five minutes of session has to be read with that in mind.

## Two checks to distrust first

**`installed_signin`** depends on the line `GREETER_LOGIN=PASS`, which the
guest prints only on one path. On this image it failed while `loginctl` showed
`session c2, uid 1000 antar, seat0, tty8, Active=yes, Type=wayland`, with kwin
and plasmashell running. A check that fails for its own reason teaches the next
person to ignore the whole gate; until that check is rewritten to read the
session state rather than a printed line, treat a lone `installed_signin=FAIL`
as a bug in the check, not in the image.

**`installed_frame`** takes the first frame over 5000 bright pixels from
`screen-installed-desktop_late.ppm`, `screen-installed-frame.ppm` or
`screen-installed.ppm`. On this image all three can be black while the menu
frame from the same session is bright, because they are captured at different
moments of the same dying screen. A black desktop frame with a bright menu
frame means the desktop painted; it does not mean the install failed.

## For the next image

Run the same gate. Expect the five install checks to pass unchanged; they are
about the installer and the boot entry, which carry over. Treat the four screen
checks as measurements of the session's display, not of the install, and read
them against the frames before drawing a conclusion.
