#!/bin/sh
# CI only: fetched by the Alpine guest over http and run as root on the console.
# It turns a bare Alpine 3.25 live system into a machine that can start the
# session, and nothing else: no display manager, no Home edition, no Plasma.
set -u

echo '=== ALPINE_BOOTSTRAP_BEGIN ==='
ip link set eth0 up 2>/dev/null
udhcpc -i eth0 -q -n -t 5 >/dev/null 2>&1
echo "addresses=$(ip -o -4 addr show 2>/dev/null | awk '{print $4}' | tr '\n' ' ')"
# The live image's own repository list points at the disc, which carries the
# installer's packages and not the desktop's. Point apk at Alpine's repositories
# before asking it for anything.
printf '%s\n' https://dl-cdn.alpinelinux.org/alpine/v3.25/main \
	https://dl-cdn.alpinelinux.org/alpine/v3.25/community > /etc/apk/repositories
sed -n '1,4p' /etc/apk/repositories

apk update 2>&1 | tail -n 3
# The X server, a window manager, a compositing manager and the tools the probe
# uses. mesa-dri-gallium gives Xorg a software GL path on a machine with no GPU.
apk add --no-cache xorg-server xinit xf86-input-libinput xf86-video-vesa \
	xf86-video-fbdev mesa-dri-gallium openbox picom xdotool xdpyinfo xwininfo \
	font-noto-arabic font-dejavu 2>&1 | tail -n 4
echo '--- sakhr package ---'
# Fetch it first and install from the local file: apk 3 reads a bare URL as a
# package name and answers "no such package".
wget -qO /tmp/sakhr-shell.apk http://10.0.2.2:8000/sakhr-shell.apk || echo 'apk download failed'
ls -l /tmp/sakhr-shell.apk
# --force-non-repository: this is a live system, and apk refuses a package that
# did not come from a configured repository unless it is told the package will
# not survive a reboot anyway.
apk add --no-cache --allow-untrusted --force-non-repository /tmp/sakhr-shell.apk 2>&1 | tail -n 12
apk info -L sakhr-shell 2>/dev/null | head -n 12
echo "sakhr_installed=$(apk info -e sakhr-shell >/dev/null 2>&1 && echo yes || echo no)"
echo 'ANTAR_CI_PACKAGES_INSTALLED'

PROBE=$(wget -qO- http://10.0.2.2:8000/which 2>/dev/null)
[ -n "$PROBE" ] || PROBE=probe.sh
echo "probe=$PROBE"
wget -qO /tmp/probe.sh "http://10.0.2.2:8000/$PROBE" || echo 'probe fetch failed'
sh /tmp/probe.sh
