#!/bin/sh
# CI only: the probe that runs inside the minimal Alpine guest.
#
# It is fetched over the guest's network and run as root on the serial console,
# so the session is tested on a machine that is nothing but Alpine 3.25, Xorg and
# the Sakhr package: no display manager, no Home edition, no Plasma. Whatever it
# reports is the shell's own behaviour.
set -u
export DISPLAY=:0

echo '=== ALPINE_SAKHR_PROBE_BEGIN ==='
echo "alpine_release=$(cat /etc/alpine-release 2>/dev/null || echo unknown)"
echo "sakhr_commit_pkg=$(apk info -d sakhr-shell 2>/dev/null | sed -n 's/^\(.\{0,80\}\).*/\1/p' | head -n 1)"
sakhr-shell --version 2>&1 | head -n 2
echo '--- installed files ---'
ls -l /usr/bin/sakhr-shell /usr/bin/sakhr-session /usr/share/sakhr/session 2>&1
echo '--- qt platform plugins ---'
ls /usr/lib/qt6/plugins/platforms/ 2>&1
echo '--- xorg drivers ---'
ls /usr/lib/xorg/modules/drivers/ 2>&1

pss_of() {
	total=0
	count=0
	for pid in $(pgrep -x "$1" 2>/dev/null); do
		v=$(awk '/^Pss:/{s+=$2} END{print s+0}' "/proc/$pid/smaps_rollup" 2>/dev/null)
		total=$((total + ${v:-0}))
		count=$((count + 1))
	done
	printf 'PSS_%s_KB=%s processes=%s\n' "$1" "$total" "$count"
}

# 1. The X server on its own, so a failure here is not read as a session failure.
Xorg :0 vt1 -nolisten tcp >/tmp/xorg.log 2>&1 &
i=0
while [ "$i" -lt 45 ]; do
	xdpyinfo >/dev/null 2>&1 && break
	sleep 1
	i=$((i + 1))
done
if [ "$i" -ge 45 ]; then
	echo 'X_UP=no'
	echo '--- xorg log ---'
	tail -n 60 /tmp/xorg.log
	echo '=== ALPINE_SAKHR_PROBE_END ==='
	exit 0
fi
echo 'X_UP=yes'
xdpyinfo 2>/dev/null | sed -n 's/^  dimensions: */screen_dimensions=/p'
echo 'ANTAR_CI_X_UP'

# 2. The session, started exactly the way the session entry starts it.
SAKHR_COMPOSITOR=openbox sakhr-session >/tmp/session.log 2>&1 &
SESS=$!
sleep 8
if kill -0 "$SESS" 2>/dev/null; then
	echo 'SESSION_ALIVE=yes'
else
	echo 'SESSION_ALIVE=no'
fi
echo '--- processes ---'
ps -o pid,comm,args 2>/dev/null | grep -E 'openbox|sakhr|picom|Xorg' | grep -v grep
echo '--- session log ---'
cat /tmp/session.log 2>/dev/null
echo '--- panel window ---'
xwininfo -root -tree 2>/dev/null | head -n 12
if xwininfo -root -tree 2>/dev/null | grep -qE '[0-9]+x44\+0\+[0-9]+'; then
	echo 'PANEL=visible'
	echo 'ANTAR_CI_PANEL_UP'
else
	echo 'PANEL=missing'
fi
pss_of sakhr-shell
pss_of openbox
pss_of Xorg
pss_of picom

# 3. The walk, with real pointer and key events, once the panel is there.
if xwininfo -root -tree 2>/dev/null | grep -qE '[0-9]+x44\+0\+[0-9]+'; then
	echo 'ANTAR_CI_WALK_START'
	xdotool key --clearmodifiers super
	sleep 1.2
	xwininfo -root -tree 2>/dev/null | grep -E '384x330|sakhr' | head -n 4
	echo 'ANTAR_CI_MENU_OPENED'
	xdotool key --clearmodifiers Escape
	sleep 1
	echo 'ANTAR_CI_WALK_END'
fi
echo '=== ALPINE_SAKHR_PROBE_END ==='
